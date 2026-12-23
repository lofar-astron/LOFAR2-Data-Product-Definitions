# latexmk configuration: compile the DDDs with LuaLaTeX, which gitversion.sty
# needs to read the Git revision.
$pdf_mode = 4;

# Pass the Git revision to gitversion.sty through environment variables, so
# that LuaLaTeX needs no --shell-escape. Without Git or a .git directory (as on
# Overleaf) they stay unset, and the revision is typeset as "not available".
{
    use File::Spec;
    my $null = File::Spec->devnull();
    delete @ENV{qw(DDD_GIT_HASH DDD_GIT_DATE DDD_GIT_DIRTY DDD_GIT_LOG)};
    my ($hash, $date) = split ' ', (`git log -1 --format="%h %cs" 2>$null` // '');
    if ($hash && $date) {
        $ENV{DDD_GIT_HASH} = $hash;
        $ENV{DDD_GIT_DATE} = $date;
        # Changes to tracked files only; untracked files are ignored.
        $ENV{DDD_GIT_DIRTY} = 1
            if `git status --porcelain --untracked-files=no 2>$null`;
        # Changes with every commit or checkout; see gitversion.sty.
        chomp($ENV{DDD_GIT_LOG} = `git rev-parse --git-path logs/HEAD 2>$null`);
    }
}
