#!/usr/bin/env bash
# Succeeds if merging the given branch delivers a new build of the module.
case "$1" in
  fix/*|feat/*|dependabot/nuget/*) ;;
  *) exit 1 ;;
esac
