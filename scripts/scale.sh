#!/bin/bash

# Script de escalado para MySQL en AKS
# Este script permite escalar MySQL y probar el autoescalado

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
    echo "Uso: $0 [OPCIÓN] [VALOR]"
    echo ""
    echo "Opciones:"
    echo "  scale-up [N]     - Escalar hacia arriba a N réplicas"
    echo "  scale-down [N]   - Escalar hacia abajo a N réplicas"
    echo "  set [N]          - Establecer número de réplicas a N"
    echo "  status           - Mostrar estado de MySQL"
    echo "  hpa              - Mostrar estado del HPA"
    echo "  vpa              - Mostrar estado del VPA"
    echo "  test-load        - Probar carga para activar autoescalado"
    echo "  monitor          - Monitorear autoescalado en tiempo real"
    echo "  help             - Mostrar esta ayuda"
    echo ""
    echo "Ejemplos:"
    echo "  $0 scale-up 3"
    echo "  $0 scale-down 1"
    echo "  $0 set 2"
    echo "  $0 status"
    echo "  $0 test-load"
    echo "  $0 monitor"
}

# Escalar MySQL
scale_mysql() {
    local action=$1
    local replicas=$2
    
    case $action in
        "scale-up")
            log "Escalando MySQL hacia arriba a $replicas réplicas..."
            kubectl scale deployment mysql --replicas=$replicas -n mysql
            ;;
        "scale-down")
            log "Escalando MySQL hacia abajo a $replicas réplicas..."
            kubectl scale deployment mysql --replicas=$replicas -n mysql
            ;;
        "set")
            log "Estableciendo número de réplicas de MySQL a $replicas..."
            kubectl scale deployment mysql --replicas=$replicas -n mysql
            ;;
        *)
            error "Acción no válida: $action"
            ;;
    esac
    
    success "Escalado completado"
}

# Mostrar estado de MySQL
show_status() {
    log "Mostrando estado de MySQL..."
    
    # Mostrar deployment
    log "Deployment:"
    kubectl get deployment mysql -n mysql
    
    # Mostrar pods
    log "Pods:"
    kubectl get pods -n mysql -l app=mysql
    
    # Mostrar servicios
    log "Servicios:"
    kubectl get svc -n mysql -l app=mysql
    
    # Mostrar PVC
    log "PVC:"
    kubectl get pvc -n mysql
    
    # Mostrar métricas de recursos
    log "Métricas de recursos:"
    kubectl top pods -n mysql -l app=mysql 2>/dev/null || echo "Métricas no disponibles"
    
    success "Estado mostrado"
}

# Mostrar estado del HPA
show_hpa() {
    log "Mostrando estado del HPA..."
    
    if kubectl get hpa mysql-hpa -n mysql &> /dev/null; then
        kubectl get hpa mysql-hpa -n mysql
        echo ""
        kubectl describe hpa mysql-hpa -n mysql
    else
        warning "HPA de MySQL no existe"
    fi
    
    success "Estado del HPA mostrado"
}

# Mostrar estado del VPA
show_vpa() {
    log "Mostrando estado del VPA..."
    
    if kubectl get vpa mysql-vpa -n mysql &> /dev/null; then
        kubectl get vpa mysql-vpa -n mysql
        echo ""
        kubectl describe vpa mysql-vpa -n mysql
    else
        warning "VPA de MySQL no existe"
    fi
    
    success "Estado del VPA mostrado"
}

# Probar carga para activar autoescalado
test_load() {
    log "Probando carga para activar autoescalado..."
    
    # Port forward para pruebas
    log "Iniciando port forward..."
    kubectl port-forward svc/mysql 3306:3306 -n mysql &
    PORT_FORWARD_PID=$!
    
    # Esperar a que el port forward esté listo
    sleep 10
    
    # Probar carga
    if command -v mysql &> /dev/null; then
        log "Generando carga en MySQL..."
        
        # Obtener contraseña
        PASSWORD=$(kubectl get secret mysql-secret -n mysql -o jsonpath='{.data.mysql-root-password}' | base64 -d)
        
        # Generar carga
        for i in {1..100}; do
            mysql -h localhost -P 3306 -u root -p$PASSWORD -e "
                SELECT COUNT(*) FROM information_schema.tables;
                SELECT COUNT(*) FROM information_schema.columns;
                SELECT COUNT(*) FROM information_schema.schemata;
                SELECT COUNT(*) FROM information_schema.routines;
                SELECT COUNT(*) FROM information_schema.triggers;
                SELECT COUNT(*) FROM information_schema.events;
                SELECT COUNT(*) FROM information_schema.views;
                SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = 'mysql';
                SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = 'information_schema';
                SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = 'performance_schema';
            " 2>/dev/null &
            
            if [ $((i % 10)) -eq 0 ]; then
                echo "Generadas $i consultas..."
            fi
        done
        
        # Esperar a que se procesen
        sleep 30
        
        # Mostrar estado después de la carga
        log "Estado después de la carga:"
        show_status
        show_hpa
        
    else
        warning "mysql client no está instalado, saltando prueba de carga"
    fi
    
    # Detener port forward
    kill $PORT_FORWARD_PID 2>/dev/null || true
    
    success "Prueba de carga completada"
}

# Monitorear autoescalado
monitor_autoscaling() {
    log "Monitoreando autoescalado en tiempo real..."
    log "Presiona Ctrl+C para detener"
    
    # Función para mostrar estado
    show_status() {
        echo "=== Estado actual ==="
        echo "Deployment:"
        kubectl get deployment mysql -n mysql --no-headers | awk '{print "  " $1 " - " $2 " replicas - " $3 " - " $4}'
        echo ""
        echo "Pods:"
        kubectl get pods -n mysql -l app=mysql --no-headers | awk '{print "  " $1 " - " $3}'
        echo ""
        echo "HPA:"
        kubectl get hpa mysql-hpa -n mysql --no-headers 2>/dev/null | awk '{print "  " $1 " - " $2 " replicas - " $3 " - " $4 " - " $5}' || echo "  HPA no disponible"
        echo ""
        echo "Métricas de recursos:"
        kubectl top pods -n mysql -l app=mysql 2>/dev/null || echo "  Métricas no disponibles"
        echo ""
        echo "---"
    }
    
    # Capturar Ctrl+C
    trap 'echo ""; success "Monitoreo detenido"; exit 0' INT
    
    # Monitorear cada 30 segundos
    while true; do
        show_status
        sleep 30
    done
}

# Función principal
main() {
    local action=${1:-"help"}
    local value=${2:-""}
    
    case $action in
        "scale-up")
            if [ -z "$value" ]; then
                error "Debes especificar el número de réplicas"
            fi
            scale_mysql "scale-up" $value
            ;;
        "scale-down")
            if [ -z "$value" ]; then
                error "Debes especificar el número de réplicas"
            fi
            scale_mysql "scale-down" $value
            ;;
        "set")
            if [ -z "$value" ]; then
                error "Debes especificar el número de réplicas"
            fi
            scale_mysql "set" $value
            ;;
        "status")
            show_status
            ;;
        "hpa")
            show_hpa
            ;;
        "vpa")
            show_vpa
            ;;
        "test-load")
            test_load
            ;;
        "monitor")
            monitor_autoscaling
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
