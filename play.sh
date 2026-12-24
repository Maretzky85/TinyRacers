#!/bin/sh
exec godot --path "$(dirname "$(readlink -f "$0")")"
