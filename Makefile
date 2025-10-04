.PHONY: help deploy deploy-infra deploy-app verify clean scale

help:
	@echo "MySQL en AKS - Makefile"
	@echo "========================"
	@echo "make deploy          - Despliega todo (infra + app)"
	@echo "make deploy-infra    - Despliega solo infraestructura"
	@echo "make deploy-app      - Despliega solo MySQL"
	@echo "make verify          - Verifica el despliegue"
	@echo "make scale-up        - Escala hacia arriba"
	@echo "make scale-down      - Escala hacia abajo"
	@echo "make clean           - Elimina todo"

deploy:
	@echo "Desplegando MySQL en AKS..."
	@./scripts/deploy.sh deploy

deploy-infra:
	@echo "Desplegando infraestructura..."
	@cd infra && terraform init && terraform apply -auto-approve

deploy-app:
	@echo "Desplegando MySQL..."
	@kubectl apply -f k8s/

verify:
	@echo "Verificando despliegue..."
	@./scripts/verify.sh all

scale-up:
	@echo "Escalando hacia arriba..."
	@./scripts/scale.sh scale-up 3

scale-down:
	@echo "Escalando hacia abajo..."
	@./scripts/scale.sh scale-down 1

clean:
	@echo "Eliminando MySQL..."
	@kubectl delete -f k8s/ --ignore-not-found=true
	@cd infra && terraform destroy -auto-approve

