import re

print(re.findall(r"(?<=foo)bar", "foobar bazbar fooqux foobar"))
print(re.findall(r"(?<!foo)bar", "foobar bazbar bar"))
print(re.findall(r"(?<=[^\d\W]{2}-)[a-z]+", "ab-cd 12-ef x-y"))
print(re.findall(r"[" + re.escape("\t\n\x0b\x0c\r ") + r"]+", "a\t\nb c\r\fd"))
