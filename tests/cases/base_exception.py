# BaseException is the root above Exception: issubclass(BaseException,
# Exception) is False, and a class deriving from BaseException directly escapes
# `except Exception` while `except BaseException` and a bare `except` catch it.
print(issubclass(BaseException, Exception), issubclass(Exception, BaseException))
print(issubclass(ValueError, BaseException), issubclass(BaseException, BaseException))
class Exit(BaseException):
    pass
class Mine(Exception):
    pass
print(issubclass(Exit, Exception), issubclass(Exit, BaseException), issubclass(Mine, BaseException))
for cls in (ValueError, Mine, Exit, BaseException):
    try:
        try:
            raise cls("boom")
        except Exception as error:
            print("Exception caught", type(error).__name__, error)
    except BaseException as error:
        print("BaseException caught", type(error).__name__, error, isinstance(error, Exception), isinstance(error, BaseException))
try:
    raise BaseException("bare")
except:
    print("bare except")
e = BaseException("x", 2)
print(repr(e), e.args)
try:
    print("%d %d" % (1,))
except TypeError as error:
    # 3.15 appends "(got 1)" to the message, so only the class is compared.
    print("TypeError", type(error).__name__)
