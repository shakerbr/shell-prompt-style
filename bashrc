# Backward-compatibility shim — Aurora now lives in aurora.sh + lib/.
# Existing setups that `source .../bashrc` continue to work unchanged.
__aurora_shim_src="${BASH_SOURCE[0]}"
case "$__aurora_shim_src" in
    */*) __aurora_shim_dir="${__aurora_shim_src%/*}" ;;
    *)   __aurora_shim_dir="." ;;
esac
# shellcheck source=aurora.sh
source "${__aurora_shim_dir}/aurora.sh"
unset __aurora_shim_src __aurora_shim_dir
