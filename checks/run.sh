set -eu
cd hw5/models
for model in peterson.smv peterson_broken.smv; do
 echo "MODEL $model"
 NuSMV "$model"
done
