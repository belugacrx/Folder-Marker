# Folder Icon Menu

Adds a right-click submenu for folders that lets you apply one of your `.ico`
files as the folder icon.

Files:
- Install.bat
- Install.ps1
- Uninstall.bat
- Uninstall.ps1
- ApplyIcon.ps1
- RunHidden.vbs

How it works:
- Put `.ico` files in the parent `Folder Icons` directory.
- Run `Install.bat`.
- Right-click a folder, choose `Change Folder Icon`, then pick an icon.
- Run `Uninstall.bat` to remove the context menu.

The menu is installed in Explorer's top context-menu group. Windows controls the
exact row order, so registry menus can be moved to the top group but not pinned
to an exact fifth slot.

The installer writes user-level registry entries under:

`HKCU:\Software\Classes\Directory\shell\ChangeFolderIcon`
