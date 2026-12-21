# Feature defaults, bulk install and capability gating

The Input-group Features default to off: they change keyboard and mouse
behaviour and the twelve interception Features need input/uinput access.
"Install all" installs only the recommended Features (catalog `default:true`),
so it never switches Input Features on by accident - enabling one stays a
deliberate choice. Features that need Hyprland (the switcher, the Windows page
and their Command Bar and Quick palette entries) are hidden when the session is
not Hyprland; the Access page reports the missing capability instead of
showing controls that cannot work.
