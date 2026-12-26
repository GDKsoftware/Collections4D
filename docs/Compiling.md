# Compiling the units

`packages\CompileD13.bat` builds the package `packages\D13\Collections4D.dproj` with Delphi 13 and leaves the compiled units, with the package files, in `Bin\<Platform>\<Debug|Release>`.

```bat
packages\CompileD13.bat [Win32|Win64|Linux64|All] [Debug|Release]
```

The default is `Win64 Release`, the arguments can be given in either order and `/?` shows the usage.

- A project can have `Bin\<Platform>\<Config>` on its search path instead of `src`.
- On Linux the `.o` files are needed next to the `.dcu` files.
- Linux64 needs the Linux SDK in Delphi.
- DCU files only work with the Delphi version that made them.
