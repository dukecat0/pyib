# A dict reader on a receiver the compiler cannot type, beside a class that
# defines a method of the same name with a different signature.
#
# `json.loads` returns whatever the document holds, so `config.get(key,
# default)` has an unsettled receiver. `Loader.get(self, name)` takes one
# argument, so no class can bind the two-argument call -- which used to fail
# the compile ("no class's 'get' takes these arguments") although the receiver
# is a dict every time. The call now dispatches on the runtime tag, and only an
# instance reaching it would be a TypeError, as in CPython.

import json


class Loader:
    def __init__(self, weights):
        self.weights = weights

    def get(self, name):
        return self.weights[name]

    def keys(self):
        return ["loader"]


def settings(text):
    config = json.loads(text)
    print(config.get("n_layer", 12), config.get("missing", "fallback"), config.get("absent"))
    print(sorted(config.keys()), sorted(config.values()), sorted(config.items()))
    return config


loader = Loader({"wte": 3})
print(loader.get("wte"), loader.keys())
print(settings('{"n_layer": 2, "n_head": 4}'))

either = [loader, json.loads('{"wte": 5}')]
for value in either:
    print(value.get("wte"))
try:
    print(either[0].get("wte", 0))
except TypeError:
    print("TypeError")
