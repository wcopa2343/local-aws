
echo "start"
docker compose --profile floci up -d 
docker compose exec terraform sh -c "terraform init && terraform apply -auto-approve -var-file=environments/dev/terraform.tfvars"
cd deploy-dh-sh

./deploy-python-lambdas.sh
./deploy-docker-lambdas.sh

echo "finish"

 