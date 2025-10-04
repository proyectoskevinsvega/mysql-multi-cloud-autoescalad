#!/bin/bash

# Script de despliegue para MySQL en AKS
# Este script despliega la infraestructura completa de MySQL en Azure

set -e

# Colores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Función para logging
log() {
    echo -e "${BLUE}[$(date +'%Y-%m-%d %H:%M:%S')]${NC} $1"
}

success() {
    echo -e "${GREEN}[$(date +'%Y-%m-%d %H:%M:%S')] ✅ $1${NC}"
}

warning() {
    echo -e "${YELLOW}[$(date +'%Y-%m-%d %H:%M:%S')] ⚠️  $1${NC}"
}

error() {
    echo -e "${RED}[$(date +'%Y-%m-%d %H:%M:%S')] ❌ $1${NC}"
    exit 1
}

# Función para mostrar ayuda
show_help() {
    echo "Uso: $0 [OPCIÓN]"
    echo ""
    echo "Opciones:"
    echo "  deploy     - Desplegar infraestructura completa"
    echo "  destroy    - Destruir infraestructura"
    echo "  plan       - Planificar despliegue"
    echo "  apply      - Aplicar cambios"
    echo "  output     - Mostrar outputs"
    echo "  status     - Mostrar estado"
    echo "  help       - Mostrar esta ayuda"
    echo ""
    echo "Ejemplos:"
    echo "  $0 deploy"
    echo "  $0 destroy"
    echo "  $0 plan"
    echo "  $0 output"
}

# Verificar prerrequisitos
check_prerequisites() {
    log "Verificando prerrequisitos..."
    
    # Verificar Azure CLI
    if ! command -v az &> /dev/null; then
        error "Azure CLI no está instalado. Instálalo desde: https://docs.microsoft.com/en-us/cli/azure/install-azure-cli"
    fi
    
    # Verificar Terraform
    if ! command -v terraform &> /dev/null; then
        error "Terraform no está instalado. Instálalo desde: https://www.terraform.io/downloads.html"
    fi
    
    # Verificar kubectl
    if ! command -v kubectl &> /dev/null; then
        error "kubectl no está instalado. Instálalo desde: https://kubernetes.io/docs/tasks/tools/install-kubectl/"
    fi
    
    # Verificar Helm
    if ! command -v helm &> /dev/null; then
        error "Helm no está instalado. Instálalo desde: https://helm.sh/docs/intro/install/"
    fi
    
    # Verificar login de Azure
    if ! az account show &> /dev/null; then
        error "No estás logueado en Azure. Ejecuta: az login"
    fi
    
    success "Prerrequisitos verificados"
}

# Configurar Azure
setup_azure() {
    log "Configurando Azure..."
    
    # Obtener información de la suscripción
    SUBSCRIPTION_ID=$(az account show --query id -o tsv)
    SUBSCRIPTION_NAME=$(az account show --query name -o tsv)
    
    log "Suscripción: $SUBSCRIPTION_NAME ($SUBSCRIPTION_ID)"
    
    # Verificar que el archivo de variables existe
    if [ ! -f "infra/terraform.tfvars" ]; then
        warning "Archivo terraform.tfvars no encontrado"
        log "Copiando archivo de ejemplo..."
        cp infra/terraform.tfvars.example infra/terraform.tfvars
        warning "Por favor, edita infra/terraform.tfvars con tus valores"
        exit 1
    fi
    
    success "Azure configurado"
}

# Inicializar Terraform
init_terraform() {
    log "Inicializando Terraform..."
    
    cd infra
    
    # Inicializar Terraform
    terraform init
    
    # Validar configuración
    terraform validate
    
    cd ..
    
    success "Terraform inicializado"
}

# Planificar despliegue
plan_terraform() {
    log "Planificando despliegue..."
    
    cd infra
    
    # Planificar
    terraform plan -out=tfplan
    
    cd ..
    
    success "Planificación completada"
}

# Aplicar despliegue
apply_terraform() {
    log "Aplicando despliegue..."
    
    cd infra
    
    # Aplicar
    terraform apply -auto-approve
    
    cd ..
    
    success "Despliegue aplicado"
}

# Configurar kubectl
setup_kubectl() {
    log "Configurando kubectl..."
    
    cd infra
    
    # Obtener credenciales de AKS
    RESOURCE_GROUP=$(terraform output -raw resource_group_name)
    CLUSTER_NAME=$(terraform output -raw aks_cluster_name)
    
    # Configurar kubectl
    az aks get-credentials --resource-group $RESOURCE_GROUP --name $CLUSTER_NAME --overwrite-existing
    
    cd ..
    
    success "kubectl configurado"
}

# Desplegar MySQL con Helm
deploy_mysql_helm() {
    log "Desplegando MySQL con Helm..."
    
    # Agregar repositorio de Bitnami
    helm repo add bitnami https://charts.bitnami.com/bitnami
    helm repo update
    
    # Crear namespace si no existe
    kubectl create namespace mysql --dry-run=client -o yaml | kubectl apply -f -
    
    # Desplegar MySQL
    helm upgrade --install mysql bitnami/mysql \
        --namespace mysql \
        --values charts/mysql-values.yaml \
        --wait \
        --timeout=10m
    
    success "MySQL desplegado con Helm"
}

# Desplegar MySQL con manifiestos
deploy_mysql_manifests() {
    log "Desplegando MySQL con manifiestos..."
    
    # Aplicar manifiestos
    kubectl apply -f k8s/
    
    # Esperar a que esté listo
    kubectl wait --for=condition=available --timeout=300s deployment/mysql -n mysql
    
    success "MySQL desplegado con manifiestos"
}

# Mostrar outputs
show_outputs() {
    log "Mostrando outputs..."
    
    cd infra
    
    # Mostrar outputs
    terraform output
    
    cd ..
    
    success "Outputs mostrados"
}

# Verificar despliegue
verify_deployment() {
    log "Verificando despliegue..."
    
    # Verificar pods
    log "Pods:"
    kubectl get pods -n mysql
    
    # Verificar servicios
    log "Servicios:"
    kubectl get svc -n mysql
    
    # Verificar PVC
    log "PVC:"
    kubectl get pvc -n mysql
    
    # Verificar HPA
    log "HPA:"
    kubectl get hpa -n mysql
    
    # Verificar VPA
    log "VPA:"
    kubectl get vpa -n mysql
    
    # Verificar CronJob
    log "CronJob:"
    kubectl get cronjob -n mysql
    
    success "Despliegue verificado"
}

# Probar conexión a MySQL
test_mysql_connection() {
    log "Probando conexión a MySQL..."
    
    # Port forward para pruebas
    log "Iniciando port forward..."
    kubectl port-forward svc/mysql 3306:3306 -n mysql &
    PORT_FORWARD_PID=$!
    
    # Esperar a que el port forward esté listo
    sleep 10
    
    # Probar conexión
    if command -v mysql &> /dev/null; then
        log "Probando conexión con mysql client..."
        mysql -h localhost -P 3306 -u root -p$(kubectl get secret mysql-secret -n mysql -o jsonpath='{.data.mysql-root-password}' | base64 -d) -e "SELECT 1;" 2>/dev/null && success "Conexión exitosa" || warning "Conexión falló"
    else
        warning "mysql client no está instalado, saltando prueba de conexión"
    fi
    
    # Detener port forward
    kill $PORT_FORWARD_PID 2>/dev/null || true
    
    success "Prueba de conexión completada"
}

# Mostrar estado
show_status() {
    log "Mostrando estado..."
    
    cd infra
    
    # Mostrar estado de Terraform
    terraform show
    
    # Mostrar outputs
    echo ""
    log "Outputs:"
    terraform output
    
    cd ..
    
    # Mostrar estado de Kubernetes
    echo ""
    log "Estado de Kubernetes:"
    kubectl get all -n mysql
    
    success "Estado mostrado"
}

# Destruir infraestructura
destroy_infrastructure() {
    log "Destruyendo infraestructura..."
    
    cd infra
    
    # Confirmar destrucción
    read -p "¿Estás seguro de que quieres destruir la infraestructura? (y/N): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        terraform destroy -auto-approve
        success "Infraestructura destruida"
    else
        log "Destrucción cancelada"
    fi
    
    cd ..
}

# Función principal
main() {
    local action=${1:-"deploy"}
    
    case $action in
        "deploy")
            log "Iniciando despliegue completo de MySQL..."
            check_prerequisites
            setup_azure
            init_terraform
            plan_terraform
            apply_terraform
            setup_kubectl
            deploy_mysql_helm
            verify_deployment
            test_mysql_connection
            show_outputs
            success "Despliegue completado exitosamente!"
            ;;
        "destroy")
            log "Iniciando destrucción de infraestructura..."
            check_prerequisites
            destroy_infrastructure
            success "Destrucción completada"
            ;;
        "plan")
            log "Planificando despliegue..."
            check_prerequisites
            setup_azure
            init_terraform
            plan_terraform
            success "Planificación completada"
            ;;
        "apply")
            log "Aplicando cambios..."
            check_prerequisites
            setup_azure
            init_terraform
            apply_terraform
            setup_kubectl
            deploy_mysql_helm
            verify_deployment
            success "Cambios aplicados"
            ;;
        "output")
            log "Mostrando outputs..."
            show_outputs
            ;;
        "status")
            log "Mostrando estado..."
            show_status
            ;;
        "help"|"-h"|"--help")
            show_help
            ;;
        *)
            error "Opción no válida: $action"
            show_help
            exit 1
            ;;
    esac
}

# Ejecutar función principal
main "$@"
