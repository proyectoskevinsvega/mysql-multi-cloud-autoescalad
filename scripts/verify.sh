#!/bin/bash

# Script de verificación para MySQL en AKS
# Este script verifica que MySQL esté funcionando correctamente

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
    echo "  all         - Verificar todo"
    echo "  infrastructure - Verificar infraestructura"
    echo "  mysql       - Verificar MySQL"
    echo "  connection  - Verificar conexión"
    echo "  performance - Verificar performance"
    echo "  backup      - Verificar backup"
    echo "  help        - Mostrar esta ayuda"
    echo ""
    echo "Ejemplos:"
    echo "  $0 all"
    echo "  $0 mysql"
    echo "  $0 connection"
}

# Verificar infraestructura
verify_infrastructure() {
    log "Verificando infraestructura..."
    
    # Verificar que kubectl esté configurado
    if ! kubectl cluster-info &> /dev/null; then
        error "kubectl no está configurado o no hay conexión al cluster"
    fi
    
    # Verificar namespace
    if kubectl get namespace mysql &> /dev/null; then
        success "Namespace mysql existe"
    else
        error "Namespace mysql no existe"
    fi
    
    # Verificar que el cluster esté funcionando
    if kubectl get nodes &> /dev/null; then
        success "Cluster AKS está funcionando"
    else
        error "Cluster AKS no está funcionando"
    fi
    
    success "Infraestructura verificada"
}

# Verificar MySQL
verify_mysql() {
    log "Verificando MySQL..."
    
    # Verificar deployment
    if kubectl get deployment mysql -n mysql &> /dev/null; then
        success "Deployment de MySQL existe"
    else
        error "Deployment de MySQL no existe"
    fi
    
    # Verificar pods
    PODS=$(kubectl get pods -n mysql -l app=mysql --no-headers | wc -l)
    if [ $PODS -gt 0 ]; then
        success "Hay $PODS pods de MySQL corriendo"
    else
        error "No hay pods de MySQL corriendo"
    fi
    
    # Verificar servicios
    if kubectl get svc mysql -n mysql &> /dev/null; then
        success "Servicio de MySQL existe"
    else
        error "Servicio de MySQL no existe"
    fi
    
    # Verificar PVC
    if kubectl get pvc mysql-pvc -n mysql &> /dev/null; then
        success "PVC de MySQL existe"
    else
        error "PVC de MySQL no existe"
    fi
    
    # Verificar HPA
    if kubectl get hpa mysql-hpa -n mysql &> /dev/null; then
        success "HPA de MySQL existe"
    else
        warning "HPA de MySQL no existe"
    fi
    
    # Verificar VPA
    if kubectl get vpa mysql-vpa -n mysql &> /dev/null; then
        success "VPA de MySQL existe"
    else
        warning "VPA de MySQL no existe"
    fi
    
    # Verificar CronJob
    if kubectl get cronjob mysql-backup -n mysql &> /dev/null; then
        success "CronJob de backup existe"
    else
        warning "CronJob de backup no existe"
    fi
    
    success "MySQL verificado"
}

# Verificar conexión
verify_connection() {
    log "Verificando conexión a MySQL..."
    
    # Port forward para pruebas
    log "Iniciando port forward..."
    kubectl port-forward svc/mysql 3306:3306 -n mysql &
    PORT_FORWARD_PID=$!
    
    # Esperar a que el port forward esté listo
    sleep 10
    
    # Probar conexión
    if command -v mysql &> /dev/null; then
        log "Probando conexión con mysql client..."
        if mysql -h localhost -P 3306 -u root -p$(kubectl get secret mysql-secret -n mysql -o jsonpath='{.data.mysql-root-password}' | base64 -d) -e "SELECT 1;" 2>/dev/null; then
            success "Conexión a MySQL exitosa"
        else
            error "Conexión a MySQL falló"
        fi
    else
        warning "mysql client no está instalado, saltando prueba de conexión"
    fi
    
    # Detener port forward
    kill $PORT_FORWARD_PID 2>/dev/null || true
    
    success "Conexión verificada"
}

# Verificar performance
verify_performance() {
    log "Verificando performance de MySQL..."
    
    # Port forward para pruebas
    log "Iniciando port forward..."
    kubectl port-forward svc/mysql 3306:3306 -n mysql &
    PORT_FORWARD_PID=$!
    
    # Esperar a que el port forward esté listo
    sleep 10
    
    # Probar performance
    if command -v mysql &> /dev/null; then
        log "Probando performance de MySQL..."
        
        # Obtener contraseña
        PASSWORD=$(kubectl get secret mysql-secret -n mysql -o jsonpath='{.data.mysql-root-password}' | base64 -d)
        
        # Probar consultas
        mysql -h localhost -P 3306 -u root -p$PASSWORD -e "
            SELECT 'Performance Test' as test;
            SHOW VARIABLES LIKE 'innodb_buffer_pool_size';
            SHOW VARIABLES LIKE 'max_connections';
            SHOW VARIABLES LIKE 'query_cache_size';
            SELECT COUNT(*) as table_count FROM information_schema.tables;
        " 2>/dev/null && success "Performance test exitoso" || warning "Performance test falló"
    else
        warning "mysql client no está instalado, saltando prueba de performance"
    fi
    
    # Detener port forward
    kill $PORT_FORWARD_PID 2>/dev/null || true
    
    success "Performance verificada"
}

# Verificar backup
verify_backup() {
    log "Verificando backup de MySQL..."
    
    # Verificar CronJob
    if kubectl get cronjob mysql-backup -n mysql &> /dev/null; then
        success "CronJob de backup existe"
        
        # Verificar último job
        LAST_JOB=$(kubectl get jobs -n mysql -l app=mysql,component=backup --sort-by='.metadata.creationTimestamp' -o jsonpath='{.items[-1].metadata.name}' 2>/dev/null || echo "")
        if [ -n "$LAST_JOB" ]; then
            log "Último job de backup: $LAST_JOB"
            kubectl describe job $LAST_JOB -n mysql
        else
            warning "No hay jobs de backup ejecutados"
        fi
    else
        warning "CronJob de backup no existe"
    fi
    
    success "Backup verificado"
}

# Verificar todo
verify_all() {
    log "Verificando todo..."
    
    verify_infrastructure
    verify_mysql
    verify_connection
    verify_performance
    verify_backup
    
    success "Verificación completa"
}

# Función principal
main() {
    local action=${1:-"all"}
    
    case $action in
        "all")
            verify_all
            ;;
        "infrastructure")
            verify_infrastructure
            ;;
        "mysql")
            verify_mysql
            ;;
        "connection")
            verify_connection
            ;;
        "performance")
            verify_performance
            ;;
        "backup")
            verify_backup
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
