from pathlib import Path


def load_agent_instruction(agent_file: str | Path, filename: str = "instructions.md") -> str:
    instructions_path = Path(agent_file).resolve().parent / filename
    return instructions_path.read_text(encoding="utf-8")
