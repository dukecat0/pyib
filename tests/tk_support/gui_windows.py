"""Real-window smoke test. No headless fallback; closes itself after checks."""
import tkinter as tk

root = tk.Tk()
root.title("pyib Tk GUI test")
root.geometry("480x380+120+120")

value = tk.StringVar(master=root, value="initial")
events = []

def changed(name, index, operation):
    events.append((index, operation, value.get()))

token = value.trace_add("write", changed)
label = tk.Label(root, text="initial")
label.pack()
entry = tk.Entry(root)
entry.insert(0, "editable text")
entry.pack()

def pressed():
    value.set("button clicked")
    label.configure(text=value.get())

button = tk.Button(root, text="Test callback", command=pressed)
button.pack()
check = tk.Checkbutton(root, text="Toggle", variable=value, onvalue="on", offvalue="off")
check.pack()
radio = tk.Radiobutton(root, text="Choose", variable=value, value="chosen")
radio.pack()
items = tk.Listbox(root, height=2)
items.insert("end", "first")
items.insert("end", "second")
items.pack()
scale = tk.Scale(root, from_=0, to=100, orient="horizontal")
scale.pack()
scrollbar = tk.Scrollbar(root, orient="vertical")
scrollbar.pack()

top = tk.Toplevel(root)
top.title("pyib Tk child window")
top.geometry("240x100+620+120")
child_label = tk.Label(top, text="Child window is alive")
child_label.pack()

def verify():
    root.update_idletasks()
    print("mapped", bool(root.winfo_ismapped()), bool(top.winfo_ismapped()))
    print("geometry", root.winfo_width() >= 400, root.winfo_height() >= 300)
    print("widgets", label.winfo_class(), entry.winfo_class(), button.winfo_class(), check.winfo_class(), radio.winfo_class(), items.winfo_class(), scale.winfo_class(), scrollbar.winfo_class())
    print("contents", entry.get(), items.get(0), items.size())
    button.invoke()
    print("button", value.get(), label.cget("text"))
    value.set("updated")
    print("traces", events)
    value.trace_remove("write", token)
    print("removed", value.trace_info())
    top.withdraw()
    root.update_idletasks()
    print("withdrawn", bool(top.winfo_ismapped()))
    top.deiconify()
    root.update()
    print("restored", bool(top.winfo_ismapped()))
    top.destroy()
    print("child destroyed", bool(top.winfo_exists()))
    root.destroy()
    print("root destroyed")

root.after(1200, verify)
root.mainloop()
print("mainloop returned")
