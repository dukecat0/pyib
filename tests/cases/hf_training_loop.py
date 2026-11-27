"""A training-loop shaped NumPy program: softmax with keepdims, cross
entropy through advanced indexing, argmax accuracy, batching with slices
and concatenate, an in-place SGD update, math.isclose."""
import math
import numpy as np


def softmax(x, axis=-1):
    e = np.exp(x - x.max(axis=axis, keepdims=True))
    return e / e.sum(axis=axis, keepdims=True)


def cross_entropy(logits, labels):
    probs = softmax(logits)
    picked = probs[np.arange(len(labels)), labels]
    return float(-np.log(picked).mean())


rng_logits = np.array([[2.0, 1.0, 0.1], [0.5, 2.5, 0.3], [1.2, 0.2, 3.1], [0.1, 0.2, 0.3]])
labels = np.array([0, 1, 2, 1])
loss = cross_entropy(rng_logits, labels)
preds = rng_logits.argmax(axis=-1)
acc = float((preds == labels).mean())
print(round(loss, 4), preds.tolist(), acc)
batches = [rng_logits[i:i + 2] for i in range(0, len(rng_logits), 2)]
print([b.shape for b in batches], np.concatenate(batches).shape)
metrics = {"loss": loss, "acc": acc}
print({k: round(v, 3) for k, v in sorted(metrics.items())}, math.isclose(acc, 0.75))
w = np.zeros((3,))
for step in range(3):
    grad = np.ones(3) * (step + 1)
    w -= 0.1 * grad
print(w, np.round(w, 2).tolist(), np.where(w < -0.3, 1, 0))
