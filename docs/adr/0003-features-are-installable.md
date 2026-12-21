# Features are installable and load lazily

Everything the suite does is a Feature listed in the Feature catalog, with an
installed/enabled state of its own. An uninstalled Feature disappears from the
whole interface and never loads; reinstalling it restores its previous
settings. Presets choose the initial set for a new user.

This is the reference app's core promise ("install only what you use") and it
is also what keeps a large suite light: only enabled Features cost memory and
CPU. The catalog, the enable state and lazy loading are therefore the first
thing built, and every later Feature plugs into them.
