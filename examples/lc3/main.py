"""Dependency-free demo, executable with CPython or pyib."""
from vm import LC3

vm = LC3()
# LEA R0, message; PUTS; HALT; .STRINGZ "Hello, LC-3!\n"
vm.load(0x3000, [0xE002, 0xF022, 0xF025,
                 72, 101, 108, 108, 111, 44, 32, 76, 67, 45, 51, 33, 10, 0])
vm.run(100)
print(vm.output, end="")
