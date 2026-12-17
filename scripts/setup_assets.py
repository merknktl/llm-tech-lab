"""Download the ignored model and dataset into this project."""

from pathlib import Path

from datasets import load_dataset
import pyarrow.ipc as ipc
from huggingface_hub import snapshot_download


ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "yerel_veri"
DATASET_ID = "5CD-AI/travel-multi-turn-chat-gemini"
MODEL_ID = "sentence-transformers/all-MiniLM-L6-v2"


def main() -> None:
    ASSETS.mkdir(exist_ok=True)

    dataset_path = ASSETS / "gezi.arrow"
    if dataset_path.is_file():
        print(f"Veri seti hazır: {dataset_path.name}")
    else:
        print(f"Veri seti indiriliyor: {DATASET_ID}")
        dataset = load_dataset(DATASET_ID, split="train")
        temporary_path = dataset_path.with_suffix(".arrow.tmp")
        try:
            with temporary_path.open("wb") as output:
                with ipc.new_stream(output, dataset.data.schema) as writer:
                    writer.write_table(dataset.data)
            temporary_path.replace(dataset_path)
        finally:
            temporary_path.unlink(missing_ok=True)
        print(f"{len(dataset):,} kayıt hazır: {dataset_path.name}")

    model_path = ASSETS / "all-MiniLM-L6-v2"
    if (model_path / "model.safetensors").is_file():
        print(f"Embedding modeli hazır: {model_path.name}")
    else:
        print(f"Embedding modeli indiriliyor: {MODEL_ID}")
        snapshot_download(
            repo_id=MODEL_ID,
            local_dir=model_path,
            ignore_patterns=["*.md", ".gitattributes"],
        )
        print(f"Model hazır: {model_path.name}")

    print("İlk çalıştırmada RAG, yerel ChromaDB arama indeksini oluşturur.")


if __name__ == "__main__":
    main()
