# MySQL Multi-Cloud (Azure AKS / AWS EKS)

Este proyecto despliega **MySQL** en **Azure Kubernetes Service (AKS)** y **Amazon Elastic Kubernetes Service (EKS)** con **autoescalado automático**, **monitoreo completo** y **alta disponibilidad**.

## 🚀 Características Principales

- **MySQL 8.0**: Base de datos relacional de última generación
- **Autoescalado**: HPA y VPA para escalado automático
- **Alta Disponibilidad**: Configuración para producción
- **Monitoreo**: Prometheus y Grafana integrados
- **Backup Automático**: Backup programado con retención
- **Seguridad**: SSL, encriptación y Network Policies
- **Performance**: Configuración optimizada para producción

## 🏗️ Arquitectura Multi-Cloud

```
┌─────────────────────────────────────────────────────────────┐
│                Multi-Cloud Architecture                       │
│  ┌─────────────────┐  ┌─────────────────┐  ┌─────────────┐ │
│  │   Azure AKS  │  │   AWS EKS       │  │   Docker    │ │
│  │   Kubernetes │  │   Kubernetes    │  │   Local     │ │
│  └─────────────────┘  └─────────────────┘  └─────────────┘ │
│           │                     │                   │       │
│  ┌────────▼─────────┐  ┌────────▼─────────┐  ┌────▼─────┐ │
│  │   MySQL Cluster  │  │   MySQL Cluster  │  │ MySQL    │ │
│  │   (Primary+Rep)  │  │   (Primary+Rep)  │  │ Cluster │ │
│  └──────────────────┘  └──────────────────┘  └──────────┘ │
│           │                     │                   │       │
│  ┌────────▼─────────┐  ┌────────▼─────────┐  ┌────▼─────┐ │
│  │   Auto Scaling   │  │   Load Balancer  │  │ Monitoring│ │
│  │   (HPA/VPA)      │  │   (Service)      │  │ (Prometheus)│ │
│  └──────────────────┘  └──────────────────┘  └──────────┘ │
└─────────────────────────────────────────────────────────────┘
```

## 📁 Estructura del Proyecto

```
mysql/
├── infra/                     # Infraestructura Azure (Terraform)
│   ├── main.tf               # Configuración principal Azure
│   ├── variables.tf          # Variables de configuración Azure
│   ├── outputs.tf            # Outputs de Terraform Azure
│   └── terraform.tfvars.example # Ejemplo de variables Azure
├── terraform/                 # Infraestructura AWS (Terraform)
│   └── aws/                  # Configuración para AWS
│       ├── main.tf           # Configuración principal AWS
│       ├── variables.tf      # Variables de configuración AWS
│       └── outputs.tf        # Outputs de Terraform AWS
├── k8s/                      # Manifiestos de Kubernetes
│   ├── namespace.yaml        # Namespace
│   ├── serviceaccount.yaml   # ServiceAccount y RBAC
│   ├── secret.yaml           # Secretos
│   ├── configmap.yaml        # Configuración
│   ├── deployment.yaml       # Deployment
│   ├── pvc.yaml             # Persistent Volume Claim
│   ├── service.yaml         # Servicio
│   ├── hpa.yaml             # Horizontal Pod Autoscaler
│   ├── vpa.yaml             # Vertical Pod Autoscaler
│   ├── networkpolicy.yaml   # Network Policy
│   ├── pdb.yaml             # Pod Disruption Budget
│   └── cronjob.yaml         # CronJob para backup
├── charts/                   # Configuración de Helm
│   └── mysql-values.yaml     # Valores de Helm
├── scripts/                  # Scripts de automatización
│   ├── deploy.sh             # Script de despliegue
│   ├── verify.sh             # Script de verificación
│   └── scale.sh              # Script de escalado
├── examples/                 # Ejemplos de aplicaciones
│   ├── nodejs-express/       # Ejemplo con Node.js
│   ├── python-flask/         # Ejemplo con Python
│   ├── java-springboot/      # Ejemplo con Java
│   └── go-gin/               # Ejemplo con Go
├── monitoring/               # Configuración de monitoreo
│   ├── prometheus-config.yaml # Configuración de Prometheus
│   └── mysql-monitoring.yaml  # Reglas de monitoreo
└── README.md                 # Este archivo
```

## 🚀 Despliegue Rápido

### Opción 1: Despliegue Automático (Recomendado)
```bash
# 1. Desplegar todo automáticamente
./scripts/deploy.sh deploy

# 2. Verificar el despliegue
./scripts/verify.sh all

# 3. Probar escalado
./scripts/scale.sh test-load
```

### Opción 2: Despliegue Manual
```bash
# 1. Configurar Azure
az login
az account set --subscription "TU-SUBSCRIPTION-ID"

# 2. Configurar variables
cp infra/terraform.tfvars.example infra/terraform.tfvars
# Editar terraform.tfvars con tus valores

# 3. Desplegar infraestructura
cd infra
terraform init
terraform plan
terraform apply
cd ..

# 4. Configurar kubectl
az aks get-credentials --resource-group <RG_NAME> --name <CLUSTER_NAME>

# 5. Desplegar MySQL
kubectl apply -f k8s/

# 6. Verificar despliegue
./scripts/verify.sh all
```

### Opción 3: Despliegue con Helm
```bash
# 1. Agregar repositorio de Bitnami
helm repo add bitnami https://charts.bitnami.com/bitnami
helm repo update

# 2. Desplegar MySQL con Helm
helm upgrade --install mysql bitnami/mysql \
  --namespace mysql \
  --values charts/mysql-values.yaml \
  --wait \
  --timeout=10m

# 3. Verificar despliegue
kubectl get pods -n mysql
```

## 🛠️ Configuración

### 1. Variables de Configuración
```bash
# Copiar archivo de ejemplo
cp infra/terraform.tfvars.example infra/terraform.tfvars

# Editar variables
nano infra/terraform.tfvars
```

### 2. Configuración Básica
```hcl
# Configuración básica
project_name = "mysql-aks"
environment = "prod"
location = "West Europe"

# Configuración de AKS
kubernetes_version = "1.28"
system_node_count = 2
system_node_size = "Standard_D2s_v3"

# Configuración de MySQL
mysql_replicas = 1
mysql_node_size = "Standard_D4s_v3"
mysql_disk_size = 100
mysql_storage_size = "20Gi"
```

### 3. Configuración de Autoescalado
```hcl
# HPA para MySQL
mysql_hpa_enabled = true
mysql_hpa_min_replicas = 1
mysql_hpa_max_replicas = 3
mysql_hpa_cpu_threshold = 70
mysql_hpa_memory_threshold = 80

# VPA para MySQL
mysql_vpa_enabled = true
mysql_vpa_update_mode = "Auto"
```

### 4. Configuración de Backup
```hcl
# Backup automático
mysql_backup_enabled = true
mysql_backup_schedule = "0 2 * * *"
mysql_backup_retention = 7
```

## 🔧 Gestión del MySQL

### Escalado Manual
```bash
# Escalar hacia arriba
./scripts/scale.sh scale-up 3

# Escalar hacia abajo
./scripts/scale.sh scale-down 1

# Establecer número específico
./scripts/scale.sh set 2
```

### Monitoreo
```bash
# Ver estado del MySQL
./scripts/scale.sh status

# Ver estado del HPA
./scripts/scale.sh hpa

# Ver estado del VPA
./scripts/scale.sh vpa

# Monitorear autoescalado
./scripts/scale.sh monitor
```

### Verificación
```bash
# Verificar todo
./scripts/verify.sh all

# Verificar infraestructura
./scripts/verify.sh infrastructure

# Verificar MySQL
./scripts/verify.sh mysql

# Verificar conexión
./scripts/verify.sh connection

# Verificar performance
./scripts/verify.sh performance

# Verificar backup
./scripts/verify.sh backup
```

## 📊 Monitoreo y Métricas

### 1. Métricas Disponibles
- **CPU**: Uso de CPU del pod
- **Memoria**: Uso de memoria del pod
- **Disco**: Uso de disco del PVC
- **Conexiones**: Número de conexiones activas
- **Consultas**: Consultas por segundo
- **Locks**: Locks de tabla y fila
- **Replicación**: Estado de la replicación
- **Backup**: Estado de los backups

### 2. Prometheus
```bash
# Verificar métricas
kubectl get pods -n monitoring
kubectl port-forward svc/prometheus 9090:9090 -n monitoring
# Acceder a http://localhost:9090
```

### 3. Grafana
```bash
# Verificar Grafana
kubectl get pods -n monitoring
kubectl port-forward svc/grafana 3000:3000 -n monitoring
# Acceder a http://localhost:3000
```

### 4. Alertas
- **MySQL Down**: MySQL está caído
- **High CPU**: Alto uso de CPU
- **High Memory**: Alto uso de memoria
- **Connection Errors**: Errores de conexión
- **Slow Queries**: Consultas lentas
- **Deadlocks**: Deadlocks detectados
- **Replication Lag**: Retraso en replicación
- **Disk Space**: Poco espacio en disco

## 🌐 Acceso a MySQL

### 1. Port Forward
```bash
# Port forward para acceso local
kubectl port-forward svc/mysql 3306:3306 -n mysql
```

### 2. Conexión desde Aplicaciones
```bash
# Obtener credenciales
kubectl get secret mysql-secret -n mysql -o jsonpath='{.data.mysql-root-password}' | base64 -d

# Conectar con mysql client
mysql -h localhost -P 3306 -u root -p
```

### 3. Conexión desde Pods
```yaml
# En tu aplicación
env:
- name: MYSQL_HOST
  value: "mysql.mysql.svc.cluster.local"
- name: MYSQL_PORT
  value: "3306"
- name: MYSQL_USER
  value: "root"
- name: MYSQL_PASSWORD
  valueFrom:
    secretKeyRef:
      name: mysql-secret
      key: mysql-root-password
- name: MYSQL_DATABASE
  value: "mysqldb"
```

## 🔄 Autoescalado

### 1. HPA (Horizontal Pod Autoscaler)
- **CPU > 70%**: Escalar hacia arriba
- **Memoria > 80%**: Escalar hacia arriba
- **Conexiones > 50**: Escalar hacia arriba
- **Consultas > 100/s**: Escalar hacia arriba

### 2. VPA (Vertical Pod Autoscaler)
- **CPU**: Ajustar requests y limits
- **Memoria**: Ajustar requests y limits
- **Modo**: Auto (automático)

### 3. Probar Autoescalado
```bash
# Generar carga para activar escalado
./scripts/scale.sh test-load

# Monitorear escalado en tiempo real
./scripts/scale.sh monitor
```

## 🐳 Ejemplos de Aplicaciones

### 1. Node.js Express
```bash
# Desplegar ejemplo Node.js
cd examples/nodejs-express
kubectl apply -f k8s/

# Probar aplicación
kubectl port-forward svc/mysql-nodejs-example 3000:3000 -n mysql
curl http://localhost:3000/health
```

### 2. Python Flask
```bash
# Desplegar ejemplo Python
cd examples/python-flask
kubectl apply -f k8s/

# Probar aplicación
kubectl port-forward svc/mysql-python-flask 5000:5000 -n mysql
curl http://localhost:5000/health
```

### 3. Java Spring Boot
```bash
# Desplegar ejemplo Java
cd examples/java-springboot
kubectl apply -f k8s/

# Probar aplicación
kubectl port-forward svc/mysql-java-springboot 8080:8080 -n mysql
curl http://localhost:8080/health
```

### 4. Go Gin
```bash
# Desplegar ejemplo Go
cd examples/go-gin
kubectl apply -f k8s/

# Probar aplicación
kubectl port-forward svc/mysql-go-gin 8080:8080 -n mysql
curl http://localhost:8080/health
```

## 🔒 Seguridad

### 1. Network Policies
- **Ingress**: Solo desde namespaces permitidos
- **Egress**: Solo a servicios necesarios
- **Puerto**: Solo puerto 3306

### 2. RBAC
- **ServiceAccount**: Cuenta de servicio dedicada
- **Roles**: Permisos mínimos necesarios
- **RoleBindings**: Asociación de permisos

### 3. Secretos
- **Contraseñas**: Almacenadas en Kubernetes Secrets
- **Conexiones**: Encriptadas con SSL
- **Backup**: Credenciales seguras

### 4. SSL/TLS
- **Conexiones**: SSL habilitado por defecto
- **Certificados**: Generados automáticamente
- **Validación**: Verificación de certificados

## 📈 Performance

### 1. Configuración Optimizada
- **InnoDB Buffer Pool**: 1GB
- **Max Connections**: 100
- **Query Cache**: 64MB
- **Temp Tables**: 64MB
- **Thread Cache**: 16

### 2. Monitoreo de Performance
- **Slow Queries**: Consultas > 2 segundos
- **Connection Pool**: Pool de conexiones
- **Lock Waits**: Esperas en locks
- **Deadlocks**: Detección de deadlocks

### 3. Optimización
- **Índices**: Índices optimizados
- **Consultas**: Consultas optimizadas
- **Configuración**: Parámetros optimizados
- **Hardware**: Recursos adecuados

## 🚨 Troubleshooting

### 1. Verificar Estado del MySQL
```bash
# Verificar pods
kubectl get pods -n mysql

# Verificar logs
kubectl logs -f deployment/mysql -n mysql

# Verificar eventos
kubectl get events -n mysql
```

### 2. Verificar Conexión
```bash
# Port forward
kubectl port-forward svc/mysql 3306:3306 -n mysql

# Probar conexión
mysql -h localhost -P 3306 -u root -p
```

### 3. Verificar Recursos
```bash
# Verificar recursos
kubectl top pods -n mysql

# Verificar PVC
kubectl get pvc -n mysql

# Verificar HPA
kubectl get hpa -n mysql
```

### 4. Verificar Backup
```bash
# Verificar CronJob
kubectl get cronjob -n mysql

# Verificar Jobs
kubectl get jobs -n mysql

# Verificar logs de backup
kubectl logs -f job/mysql-backup-<timestamp> -n mysql
```

## 📚 Casos de Uso

### 1. API REST
```bash
# Endpoint básico
curl http://api.yourdomain.com/health

# Con información de la base de datos
curl http://api.yourdomain.com/stats
```

### 2. Aplicaciones Web
```bash
# Aplicación web
curl http://app.yourdomain.com

# Con base de datos
curl http://app.yourdomain.com/users
```

### 3. Microservicios
```bash
# Servicio de usuarios
curl http://users.yourdomain.com/health

# Servicio de productos
curl http://products.yourdomain.com/health
```

## 🔧 Comandos Útiles

### 1. Gestión del MySQL
```bash
# Escalar MySQL
kubectl scale deployment mysql --replicas=3 -n mysql

# Reiniciar MySQL
kubectl rollout restart deployment mysql -n mysql

# Verificar rollout
kubectl rollout status deployment mysql -n mysql
```

### 2. Gestión de Secretos
```bash
# Ver secretos
kubectl get secrets -n mysql

# Ver contenido de secreto
kubectl get secret mysql-secret -n mysql -o yaml

# Actualizar secreto
kubectl create secret generic mysql-secret \
  --from-literal=mysql-root-password=newpassword \
  -n mysql --dry-run=client -o yaml | kubectl apply -f -
```

### 3. Gestión de PVC
```bash
# Ver PVC
kubectl get pvc -n mysql

# Ver detalles de PVC
kubectl describe pvc mysql-pvc -n mysql

# Expandir PVC
kubectl patch pvc mysql-pvc -n mysql -p '{"spec":{"resources":{"requests":{"storage":"50Gi"}}}}'
```

### 4. Gestión de HPA
```bash
# Ver HPA
kubectl get hpa -n mysql

# Ver detalles de HPA
kubectl describe hpa mysql-hpa -n mysql

# Actualizar HPA
kubectl patch hpa mysql-hpa -n mysql -p '{"spec":{"minReplicas":2}}'
```

## 📋 Checklist de Despliegue

### Antes del Despliegue
- [ ] Azure CLI instalado y configurado
- [ ] Terraform instalado
- [ ] kubectl instalado
- [ ] Helm instalado
- [ ] Variables de configuración editadas
- [ ] Cluster AKS creado

### Durante el Despliegue
- [ ] Infraestructura desplegada
- [ ] Cluster AKS configurado
- [ ] MySQL desplegado
- [ ] HPA configurado
- [ ] VPA configurado
- [ ] Monitoreo configurado

### Después del Despliegue
- [ ] MySQL funcionando
- [ ] Conexión verificada
- [ ] Autoescalado probado
- [ ] Backup funcionando
- [ ] Monitoreo funcionando
- [ ] Alertas configuradas

## 🎯 Ventajas vs PostgreSQL

### Ventajas de MySQL
- ✅ **Simplicidad**: Más fácil de configurar
- ✅ **Performance**: Excelente para aplicaciones web
- ✅ **Compatibilidad**: Amplia compatibilidad
- ✅ **Herramientas**: Muchas herramientas disponibles
- ✅ **Comunidad**: Gran comunidad de usuarios

### Cuándo Usar MySQL
- Aplicaciones web tradicionales
- Sistemas de gestión de contenido
- Aplicaciones que requieren compatibilidad
- Equipos con experiencia en MySQL
- Aplicaciones que no requieren características avanzadas

### Cuándo Usar PostgreSQL
- Aplicaciones que requieren características avanzadas
- Sistemas que requieren integridad referencial
- Aplicaciones que requieren tipos de datos avanzados
- Sistemas que requieren transacciones complejas
- Aplicaciones que requieren escalabilidad extrema

## 📚 Recursos Adicionales

- [MySQL Documentation](https://dev.mysql.com/doc/)
- [Kubernetes Documentation](https://kubernetes.io/docs/)
- [Terraform Azure Provider](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs)
- [Helm Documentation](https://helm.sh/docs/)
- [Prometheus Documentation](https://prometheus.io/docs/)
- [Grafana Documentation](https://grafana.com/docs/)

---

**Características clave:**
- ✅ Autoescalado automático con HPA y VPA
- ✅ Alta disponibilidad y redundancia
- ✅ Monitoreo completo con Prometheus
- ✅ Backup automático programado
- ✅ Seguridad con Network Policies
- ✅ Performance optimizada para producción
