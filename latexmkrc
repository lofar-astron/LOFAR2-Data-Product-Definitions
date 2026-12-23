# latexmk configuration: compile the DDDs with LuaLaTeX, which gitversion.sty
# needs to read the Git revision.
$pdf_mode = 4;

# Pass the Git revision to gitversion.sty through environment variables, so
# that LuaLaTeX needs no --shell-escape. Without Git or a .git directory (as on
# Overleaf) they stay unset, and the revision is typeset as "not available".
{
    use File::Spec;
    my $null = File::Spec->devnull();
    delete @ENV{grep { /^DDD_GIT_/ } keys %ENV};
    my ($hash, $date) = split ' ', (`git log -1 --format="%h %cs" 2>$null` // '');
    if ($hash && $date) {
        $ENV{DDD_GIT_HASH} = $hash;
        $ENV{DDD_GIT_DATE} = $date;
        # Changes to tracked files only; untracked files are ignored.
        $ENV{DDD_GIT_DIRTY} = 1
            if `git status --porcelain --untracked-files=no 2>$null`;
        # Each document has its own release tags, DDD-NNN_vX.YY.ZZ. Describe HEAD
        # relative to those of every document that has any; gitversion.sty
        # picks the right one. Other tags, e.g. DDD-NNN_vX.YY.ZZ-rc1, are ignored.
        my %numbers = map { /^DDD-(\d{3})_v\d{1,2}\.\d\d\.\d\d$/ ? ($1 => 1) : () }
            `git tag --list "DDD-*_v*" 2>$null`;
        for my $n (sort keys %numbers) {
            # The same format as Git patterns, for X of one and of two digits
            my $match = join ' ', map { qq(--match "DDD-${n}_v$_.[0-9][0-9].[0-9][0-9]") }
                '[0-9]', '[0-9][0-9]';
            chomp(my $describe = `git describe --tags $match 2>$null`);
            chomp(my $tag = `git describe --tags --abbrev=0 $match 2>$null`);
            next unless $describe && $tag;
            $ENV{"DDD_GIT_DESCRIBE_$n"} = $describe;
            $ENV{"DDD_GIT_TAG_$n"} = $tag;
        }
        # Also write all this to a file in the .git directory. gitversion.sty
        # opens it, so that latexmk sees it as an input file and rebuilds the
        # document after e.g. a commit or a new tag.
        my $info = join '', map { "$_=$ENV{$_}\n" } sort grep { /^DDD_GIT_/ } keys %ENV;
        chomp(my $file = `git rev-parse --git-path ddd-gitversion 2>$null`);
        if (open my $fh, '>', $file) {
            print $fh $info;
            close $fh;
            $ENV{DDD_GIT_FILE} = $file;
        }
    }
}
