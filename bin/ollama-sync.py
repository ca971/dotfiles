#!/usr/bin/env python3
# ═══════════════════════════════════════════════════════════════════════════
# @file        bin/ollama-sync.py
# @description Synchronize the local Ollama model inventory using pinned,
#              RAM-safe, MLX-aware selection rules.
# @author      ca971
# @license     MIT
# @since       2026-12-17
# @see         README.md
# ═══════════════════════════════════════════════════════════════════════════

"""Ollama Sync Engine - Apple Silicon (18GB RAM) Edition.

Synchronizes pinned and trending Ollama models with MLX prioritization,
RAM-safe size limits, embedding exclusion, and free-tier cloud filtering.
"""

import argparse
import logging
import os
import re
import subprocess
import urllib.error
import urllib.request
from concurrent.futures import ThreadPoolExecutor, as_completed

# --- CONFIGURATION & LOGGING ---
logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(message)s",
    datefmt="%H:%M:%S",
)
logger = logging.getLogger("ollama-sync")


def ollama_subprocess_env() -> dict[str, str]:
    """Return a non-interactive environment for Ollama CLI subprocesses."""
    env = os.environ.copy()
    env["NO_COLOR"] = "1"
    env["TERM"] = "dumb"
    return env


# Quotas for TRENDING models (in addition to PINNED_MODELS)
MAX_TRENDING_LOCAL = 3
MAX_TRENDING_CLOUD = 3

# Safe ceiling for 18GB Unified Memory (leaves ~7.5GB for macOS & apps)
MAX_LOCAL_SIZE_GB = 10.5

# Exclude embedding, reranker, and pure audio models from trending LLM slots
EXCLUDED_KEYWORDS = ("embed", "bge-", "minilm", "rerank", "-audio", "whisper")

# Exclude GPU-specific quantization formats not optimized for Apple Silicon
INCOMPATIBLE_TAGS = ("nvfp4", "mxfp4", "fp8", "awq", "gptq", "exl2")

PINNED_MODELS = [
    "gemma4:12b-mlx",  # Optimized MLX local model for Apple Silicon (fast generation & 256k context)
    "gemma4:31b-cloud",  # High-performance remote cloud model for heavy general tasks
    "deepseek-coder-v2:16b",  # Powerful Mixture-of-Experts (MoE) model for multi-language coding & repo analysis
    "deepseek-r1:14b",  # Added for advanced step-by-step reasoning & logic
    "qwen2.5-coder:14b",  # Benchmark reference local model for programming, debugging, & scripting
    "qwen3:14b",  # Highly capable general-purpose assistant for writing, synthesis, & analysis
    "codellama:13b",  # Reliable historical local model for function generation and pure code completion
    "kimi-k3.1-pro:cloud",  # Premium cloud model for advanced long-context tasks
    "inkling-2-small:cloud",  # Specialized cloud model for agentic workflows and tool use
    "nemotron-3-super:cloud",  # NVIDIA flagship cloud model for strong agentic, complex reasoning and conversational capabilities
]
# -------------------------------


def parse_size_to_gb(size_str: str) -> float:
    """Convert Ollama size strings (e.g., '8.2GB', '950MB') to float GB."""
    match = re.match(r"([\d.]+)\s*(GB|MB|TB)", size_str.strip(), re.IGNORECASE)
    if not match:
        return 999.0
    val, unit = float(match.group(1)), match.group(2).upper()
    if unit == "TB":
        return val * 1024.0
    if unit == "GB":
        return val
    if unit == "MB":
        return val / 1024.0
    return 999.0


def get_installed_models() -> list[str]:
    res = subprocess.run(
        ["ollama", "list"],
        capture_output=True,
        text=True,
        check=False,
        env=ollama_subprocess_env(),
    )
    if res.returncode != 0:
        logger.error("Failed to execute 'ollama list'. Is Ollama running?")
        return []
    lines = res.stdout.strip().splitlines()[1:]
    return [line.split()[0] for line in lines if line.strip()]


def fetch_catalog_models(sort: str = "newest") -> list[str]:
    """Fetch models from Ollama library sorted by 'newest' or 'popular'."""
    url = f"https://ollama.com/library?sort={sort}"
    req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
    try:
        html = urllib.request.urlopen(req, timeout=10).read().decode("utf-8")
        models = re.findall(r'href="/library/([a-zA-Z0-9._-]+)"', html)
        return [
            m
            for m in dict.fromkeys(models)
            if not any(kw in m.lower() for kw in EXCLUDED_KEYWORDS)
        ]
    except (urllib.error.URLError, TimeoutError, ValueError) as e:
        logger.warning(f"Could not fetch catalog ({url}): {e}")
        return []


def select_best_tags_for_mac(base_model: str) -> tuple[str | None, str | None]:
    """Parse /library/<model>/tags cleanly to pick the best MLX/local tag <= MAX_LOCAL_SIZE_GB
    and a free :cloud tag if available.
    """
    url = f"https://ollama.com/library/{base_model}/tags"
    req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
    try:
        html = urllib.request.urlopen(req, timeout=10).read().decode("utf-8")
    except (urllib.error.URLError, TimeoutError, ValueError):
        return None, None

    # Strip HTML tags into normalized whitespace-separated tokens for resilient parsing
    text = re.sub(r"<[^>]+>", " ", html)
    text = re.sub(r"\s+", " ", text)

    # Find occurrences of "base_model:tag" followed shortly by size (e.g. 8.5GB) or "Cloud"
    pattern = re.compile(
        rf"\b{re.escape(base_model)}:([a-zA-Z0-9._-]+)\b(.{{0,120}}?)(?=\b{re.escape(base_model)}:|$)"
    )

    mlx_candidates: list[tuple[float, str]] = []
    std_candidates: list[tuple[float, str]] = []
    latest_size: float | None = None
    has_free_cloud = False

    for match in pattern.finditer(text):
        tag = match.group(1)
        context = match.group(2)
        full_name = f"{base_model}:{tag}"

        if any(bad in tag.lower() for bad in INCOMPATIBLE_TAGS):
            continue

        if tag == "cloud" or "cloud" in tag.lower():
            if "$$" not in context:
                has_free_cloud = True
            continue

        # Some tags show "Cloud" in their metadata instead of a file size
        if re.search(r"\bCloud\b", context) and not re.search(
            r"\d+(?:\.\d+)?\s*(?:GB|MB|TB)", context, re.IGNORECASE
        ):
            if "$$" not in context:
                has_free_cloud = True
            continue

        size_match = re.search(
            r"(\d+(?:\.\d+)?\s*(?:GB|MB|TB))", context, re.IGNORECASE
        )
        if not size_match:
            continue

        size_gb = parse_size_to_gb(size_match.group(1))
        if size_gb > MAX_LOCAL_SIZE_GB:
            continue

        if "mlx" in tag.lower():
            mlx_candidates.append((size_gb, full_name))
        else:
            if tag == "latest":
                latest_size = size_gb
            std_candidates.append((size_gb, full_name))

    # 1. Priority: Largest MLX model fitting in 18GB RAM
    best_local = None
    if mlx_candidates:
        mlx_candidates.sort(key=lambda x: x[0], reverse=True)
        best_local = mlx_candidates[0][1]
    # 2. Fallback: :latest if it fits in RAM
    elif latest_size is not None:
        best_local = f"{base_model}:latest"
    # 3. Fallback: Largest standard quantized tag fitting in RAM
    elif std_candidates:
        std_candidates.sort(key=lambda x: x[0], reverse=True)
        best_local = std_candidates[0][1]

    best_cloud = f"{base_model}:cloud" if has_free_cloud else None
    return best_local, best_cloud


def process_model_action(action: str, model: str, dry_run: bool) -> None:
    """Execute model pulling or removal safely with parallelism support."""
    if dry_run:
        logger.info(f"[DRY-RUN] Would {action} model: {model}")
        return

    if action == "remove":
        logger.info(f"[-] Removing model: {model}")
        subprocess.run(
            ["ollama", "rm", model],
            check=False,
            capture_output=True,
            env=ollama_subprocess_env(),
        )
    elif action == "pull":
        logger.info(f"[*] Syncing/Installing model: {model}")
        # Interactive progress spinners query the terminal (OSC 11 and cursor
        # position) and can leave their replies in the shell input buffer when
        # several pulls run concurrently. Capture the pull so it stays non-TTY.
        result = subprocess.run(
            ["ollama", "pull", model],
            check=False,
            stdin=subprocess.DEVNULL,
            capture_output=True,
            text=True,
            encoding="utf-8",
            errors="replace",
            env=ollama_subprocess_env(),
        )
        if result.returncode != 0:
            detail = (result.stderr or result.stdout).strip().splitlines()
            logger.error(
                "Failed to pull %s: %s",
                model,
                detail[-1] if detail else f"exit status {result.returncode}",
            )


def parse_arguments() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Automated Ollama Model Synchronizer")
    parser.add_argument(
        "--dry-run",
        action="store_true",
        help="Simulate changes without modifying local models",
    )
    return parser.parse_args()


def sync(dry_run: bool = False) -> None:
    installed = get_installed_models()

    # Combine newest releases first (for trending discoveries) and all-time popular models
    newest_models = fetch_catalog_models(sort="newest")
    popular_models = fetch_catalog_models(sort="popular")
    candidates = list(dict.fromkeys(newest_models[:25] + popular_models[:15]))

    if candidates:
        logger.info(f"Top trending candidates: {', '.join(candidates[:8])}")

    targets = list(PINNED_MODELS)
    pinned_bases = {m.split(":")[0] for m in PINNED_MODELS}

    trending_local_added = 0
    trending_cloud_added = 0

    for base in candidates:
        if (
            trending_local_added >= MAX_TRENDING_LOCAL
            and trending_cloud_added >= MAX_TRENDING_CLOUD
        ):
            break

        if base in pinned_bases:
            continue

        best_local, best_cloud = select_best_tags_for_mac(base)

        if (
            trending_local_added < MAX_TRENDING_LOCAL
            and best_local
            and best_local not in targets
        ):
            logger.info(f"[+] Selected trending local model: {best_local}")
            targets.append(best_local)
            trending_local_added += 1

        if (
            trending_cloud_added < MAX_TRENDING_CLOUD
            and best_cloud
            and best_cloud not in targets
        ):
            logger.info(f"[+] Selected trending cloud model: {best_cloud}")
            targets.append(best_cloud)
            trending_cloud_added += 1

    to_remove = [n for n in installed if n not in targets]
    to_sync = targets

    with ThreadPoolExecutor(max_workers=4) as executor:
        futures = []
        for m in to_remove:
            futures.append(executor.submit(process_model_action, "remove", m, dry_run))
        for m in to_sync:
            futures.append(executor.submit(process_model_action, "pull", m, dry_run))

        for future in as_completed(futures):
            future.result()

    logger.info("Ollama synchronization completed successfully.")


if __name__ == "__main__":
    args = parse_arguments()
    sync(dry_run=args.dry_run)
