# Regenerate with: vhs assets/demo.tape   (run from the repo root)
# Runs the real status script against the repo's own status fixtures,
# renamed to a sample feature.
Output assets/demo.gif

Set Shell "bash"
Set FontSize 22
Set Width 1000
Set Height 340
Set Padding 24
Set Theme "Catppuccin Mocha"
Set TypingSpeed 35ms

Hide
Type `export PS1='$ ' R=$PWD S=$(mktemp -d)` Enter
Type `stage() { rm -rf $S/p; mkdir -p $S/p; cp -r $R/tests/fixtures/status/synthetic/$1/. $S/p; mv $S/p/specs/001-x $S/p/specs/003-invoice-export; cd $S/p; clear; }` Enter
Type `status() { bash $R/plugins/sdd/skills/sdd-flow/scripts/sdd-status.sh; }` Enter
Type `stage p2-spec` Enter
Show

Type "# the script behind /sdd:status, at five points of one feature"
Enter
Sleep 1.2s
Type "status"
Enter
Sleep 2.6s

Hide
Type `stage p3-clarify` Enter
Show
Type "status"
Enter
Sleep 2.6s

Hide
Type `stage p5-tasks` Enter
Show
Type "status"
Enter
Sleep 2.6s

Hide
Type `stage p6-implement` Enter
Show
Type "status"
Enter
Sleep 2.6s

Hide
Type `stage closed` Enter
Show
Type "status"
Enter
Sleep 3s
