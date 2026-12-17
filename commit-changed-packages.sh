#!/bin/sh

set -e

COLOR_RED='\033[0;31m'
COLOR_GREEN='\033[0;32m'
COLOR_YELLOW='\033[0;33m'
COLOR_BLUE='\033[0;94m'
COLOR_PURPLE='\033[0;35m'
COLOR_OFF='\033[0m'

run() {
    printf '%b\n' "${COLOR_PURPLE}==>${COLOR_OFF} ${COLOR_GREEN}$*${COLOR_OFF}" >&2
    "$@"
}


addnew() {
    SRC_URL="$(sed -n '/^src-url: /p' "$1" | cut -c10-)"

    unset VERSION

    if [ -n "$SRC_URL" ] ; then
        VERSION="$(../extract-version "$SRC_URL")"

        VERSION=" $VERSION"
    fi

    printf '\n=====================================================>\n\n'

    printf "addnew package ${1%.yml}$VERSION\n\n"

    bat --language=diff --paging=never --color=always --theme=Dracula --style=plain "$1"

    if [ "$DRYRUN" = 1 ] ; then
        return
    fi

    echo

    run git add "$1"
    run git commit -m "addnew package ${1%.yml}$VERSION"
    run git push origin master
}

get_updated_version() {
    unset VERSION_OLD
    unset VERSION_NEW


    for i in 1 2 3 4
    do
        case $i in
            1)  VERSION_OLD="$(git diff -U0 "$1" | grep '^-version: ' | cut -c11-)"
                ;;
            2)  SRC_URL_OLD="$(git diff -U0 "$1" | grep '^-src-url: ' | cut -c11-)"
                VERSION_OLD="$(../extract-version "$SRC_URL_OLD")"
                ;;
            3)  GIT_TAG_OLD="$(git diff -U0 "$1" | grep '^-git-tag: ' | cut -c11-)"
                VERSION_OLD="$(../extract-version "$GIT_TAG_OLD")"
                ;;
            4)  GIT_REF_OLD="$(git diff -U0 "$1" | grep '^-git-ref: ' | cut -c11-)"
                VERSION_OLD="$(../extract-version "$GIT_REF_OLD")"
                ;;
        esac

        [ -n "$VERSION_OLD" ] && break
    done


    for i in 1 2 3 4
    do
        case $i in
            1)  VERSION_NEW="$(git diff -U0 "$1" | grep '^+version: ' | cut -c11-)"
                ;;
            2)  SRC_URL_NEW="$(git diff -U0 "$1" | grep '^+src-url: ' | cut -c11-)"
                VERSION_NEW="$(../extract-version "$SRC_URL_NEW")"
                ;;
            3)  GIT_TAG_NEW="$(git diff -U0 "$1" | grep '^+git-tag: ' | cut -c11-)"
                VERSION_NEW="$(../extract-version "$GIT_TAG_NEW")"
                ;;
            4)  GIT_REF_NEW="$(git diff -U0 "$1" | grep '^+git-ref: ' | cut -c11-)"
                VERSION_NEW="$(../extract-version "$GIT_REF_NEW")"
                ;;
        esac

        [ -n "$VERSION_NEW" ] && break
    done

    return 0
}

update() {
    get_updated_version "$@"

    unset VERSION

    if [ "$VERSION_OLD" != "$VERSION_NEW" ] ; then
        VERSION=" $VERSION_OLD -> $VERSION_NEW"
    fi

    printf '\n=====================================================>\n\n'

    printf "update package ${1%.yml}$VERSION\n\n"

    git diff -U0 "$1" | grep -E '^[+-]' | grep -vE '^(---|\+\+\+)' | bat --language=diff --paging=never --color=always --theme=Dracula --style=plain

    if [ "$DRYRUN" = 1 ] ; then
        return
    fi

    printf '\n'

    run git add "$1"
    run git commit -m "update package ${1%.yml}$VERSION"
    run git push origin master
}

###########################################################

unset DRYRUN

[ "$1" = '--dryrun' ] && DRYRUN=1

cd formula

for item in $(git status -s | sed -e 's|^ ||' -e 's| |:|g')
do
    s="${item%%:*}"
    f="${item#"$s:"}"
    f="${f#:}"

    case $f in
        */*)
            continue
            ;;
        *.yml)
            case $s in
                M)  update "$f"
                    ;;
                A)  addnew "$f"
                    ;;
                D)
                    run git add "$f"
                    run git commit -m "delete package ${f%.yml}"
                    run git push origin master
                    ;;
                \?\?)
                    addnew "$f"
            esac
    esac
done
