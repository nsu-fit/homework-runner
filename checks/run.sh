#!/bin/bash
set -eu
for p in temporalMc/models/*.smv; do echo MODEL:$p; NuSMV -ctt -r "$p"; done
