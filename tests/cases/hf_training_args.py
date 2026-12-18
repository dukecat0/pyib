"""A TrainingArguments-style dataclass with field(default_factory=...), a
warmup schedule, training history, json, f-strings and zip(*pairs)."""
import json
from dataclasses import dataclass, field
from typing import List, Optional


@dataclass
class TrainingArguments:
    output_dir: str
    learning_rate: float = 5e-5
    num_train_epochs: int = 3
    warmup_ratio: float = 0.0
    tags: List[str] = field(default_factory=list)
    seed: Optional[int] = None

    def to_dict(self):
        return {k: getattr(self, k) for k in ["output_dir", "learning_rate", "num_train_epochs", "tags", "seed"]}


def linear_schedule(step, total, warmup):
    if step < warmup:
        return step / max(1, warmup)
    return max(0.0, (total - step) / max(1, total - warmup))


args = TrainingArguments("out", learning_rate=1e-3, tags=["a"])
print(args)
print(json.dumps(args.to_dict(), sort_keys=True))
total = 10
warm = int(total * 0.2)
lrs = [round(args.learning_rate * linear_schedule(s, total, warm), 6) for s in range(total)]
print(lrs)
history = []
for epoch in range(args.num_train_epochs):
    loss = 1.0 / (epoch + 1)
    history.append({"epoch": epoch, "loss": loss})
best = min(history, key=lambda h: h["loss"])
print(best, f"{best['loss']:.3f}", len(history))
log = "\n".join(f"epoch {h['epoch']}: {h['loss']:.4f}" for h in history)
print(log)
chunks = [list(range(10))[i:i + 3] for i in range(0, 10, 3)]
print(chunks, [sum(c) / len(c) for c in chunks])
print(*zip(*[(1, "a"), (2, "b")]))
