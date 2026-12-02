# env.sh - source this to set machine-correct paths for this repo.
#   source /path/to/<repo>/env.sh
# PATH_TO_REPO is this file's directory, so it is right wherever the repo is cloned.
_env_src="${BASH_SOURCE[0]:-$0}"
export PATH_TO_REPO="$(cd "$(dirname "$_env_src")" && pwd)"
unset _env_src

# Machine detection by filesystem (works on compute nodes too, unlike hostname).
if [ -d /scratch-calder ]; then
    export MACHINE=calder
    export SCRATCH_HOST=/scratch-calder/users/phymku
    export SCRATCH_AIRE=/scratch-aire/phymku
elif [ -d /mnt/scratch/phymku ]; then
    export MACHINE=aire
    export SCRATCH_HOST=/mnt/scratch/phymku
    export SCRATCH_AIRE=/mnt/scratch/phymku
elif [ -d /localhome/phymku ]; then
    export MACHINE=wavechasm
    export SCRATCH_HOST=/localhome/phymku
    unset SCRATCH_AIRE
else
    export MACHINE=other
    export SCRATCH_HOST="$HOME"
    unset SCRATCH_AIRE
    echo "env.sh: unrecognised machine, using \$HOME defaults" >&2
fi
