; Same program as main.py; assemble externally to run with run.py.
.ORIG x3000
    LEA R0, MESSAGE
    PUTS
    HALT
MESSAGE .STRINGZ "Hello, LC-3!\n"
.END
