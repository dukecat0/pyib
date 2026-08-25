import tkinter as tk

root = tk.Tk()

var = tk.StringVar(value="off")
cb = tk.Checkbutton(root, text="hi", variable=var, onvalue="on", offvalue="off", command=lambda: print(f"cb toggled var={var.get()}"))
cb.pack()

print(f"var {var.get()}")
var.set("on")
print(f"var2 {var.get()}")

rb_var = tk.StringVar(value="a")
rb1 = tk.Radiobutton(root, text="A", variable=rb_var, value="a", command=lambda: print(f"rb now {rb_var.get()}"))
rb2 = tk.Radiobutton(root, text="B", variable=rb_var, value="b", command=lambda: print(f"rb now {rb_var.get()}"))
rb1.pack()
rb2.pack()
print(f"rb {rb_var.get()}")

sv = tk.StringVar()
sc = tk.Scale(root, from_=0, to=100, orient="horizontal", variable=sv, command=lambda v: print(f"scale {v}"))
sc.pack()
print("scale ok")

lb = tk.Listbox(root, height=4)
lb.pack()
print("listbox ok")

sb = tk.Scrollbar(root, orient="vertical")
sb.pack()
print("scrollbar ok")

top = tk.Toplevel(root)
lab = tk.Label(top, text="top")
lab.pack()
print("toplevel ok")
print("done — close windows to exit")

root.mainloop()
