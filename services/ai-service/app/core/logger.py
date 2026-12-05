import logging
from pathlib import Path
from app.core.config import get_settings


class UppercaseFormatter(logging.Formatter):
    def format(self, record: logging.LogRecord) -> str:
        record.levelname = record.levelname.upper()
        return super().format(record)


def get_logger() -> logging.Logger:
    logger = logging.getLogger("ai_service")
    if logger.handlers:
        return logger

    project_root = Path(__file__).resolve().parents[2]
    logs_dir = project_root / "logs"
    logs_dir.mkdir(parents=True, exist_ok=True)

    formatter = UppercaseFormatter("%(asctime)s [%(levelname)s] %(message)s")

    stream_handler = logging.StreamHandler()
    stream_handler.setFormatter(formatter)

    file_handler = logging.FileHandler(logs_dir / "ai-service.log", encoding="utf-8")
    file_handler.setFormatter(formatter)

    settings = get_settings()
    level = getattr(logging, settings.log_level, logging.INFO)
    logger.setLevel(level)
    logger.addHandler(stream_handler)
    logger.addHandler(file_handler)
    logger.propagate = False

    return logger
