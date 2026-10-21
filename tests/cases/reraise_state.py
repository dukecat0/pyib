def reraise():
    raise

try:
    raise
except RuntimeError as error:
    print(str(error))

# An inner handler restores the outer exception for a later bare raise.
try:
    try:
        raise ValueError('outer')
    except ValueError:
        try:
            raise TypeError('inner')
        except TypeError as error:
            print(str(error))
            for index in range(3):
                garbage = [index]
        reraise()
except ValueError as error:
    print(str(error))

# Catching the same instance twice must keep it alive for the outer handler.
try:
    try:
        raise ValueError('same instance')
    except ValueError:
        try:
            reraise()
        except ValueError:
            pass
        for index in range(3):
            garbage = [index]
        reraise()
except ValueError as error:
    print(str(error))

# Unmatched clauses and finally cleanup use bytecode RERAISE's operand.
try:
    try:
        raise ValueError('unmatched')
    except TypeError:
        print('wrong handler')
except ValueError as error:
    print(str(error))

try:
    try:
        raise ValueError('finally')
    finally:
        print('cleanup')
except ValueError as error:
    print(str(error))

try:
    reraise()
except RuntimeError as error:
    print(str(error))

try:
    try:
        raise ValueError('original')
    except ValueError:
        reraise()
except ValueError as error:
    print(str(error))

try:
    raise
except RuntimeError as error:
    print(str(error))

try:
    raise ValueError('finished')
except ValueError:
    pass

try:
    reraise()
except RuntimeError as error:
    print(str(error))
