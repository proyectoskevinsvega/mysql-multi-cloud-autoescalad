# MySQL Node.js Express Example

Este es un ejemplo de aplicación Node.js con Express que se conecta a MySQL en Kubernetes.

## 🚀 Características

- **Node.js 18**: Runtime de JavaScript
- **Express**: Framework web para Node.js
- **MySQL**: Base de datos relacional
- **Docker**: Containerización
- **Kubernetes**: Orquestación de contenedores
- **Swagger**: Documentación de API
- **Rate Limiting**: Limitación de peticiones
- **CORS**: Cross-Origin Resource Sharing
- **Helmet**: Seguridad HTTP
- **Compression**: Compresión de respuestas
- **Validation**: Validación de datos
- **Health Checks**: Verificación de salud

## 📁 Estructura del Proyecto

```
nodejs-express/
├── app.js                 # Aplicación principal
├── package.json           # Dependencias de Node.js
├── Dockerfile             # Imagen de Docker
├── env.example            # Variables de entorno de ejemplo
├── README.md              # Este archivo
├── k8s/                   # Manifiestos de Kubernetes
│   ├── deployment.yaml    # Deployment
│   ├── service.yaml       # Servicio
│   ├── ingress.yaml       # Ingress
│   └── configmap.yaml     # ConfigMap
└── tests/                 # Pruebas
    ├── unit/              # Pruebas unitarias
    └── integration/        # Pruebas de integración
```

## 🛠️ Desarrollo Local

### 1. Instalar dependencias
```bash
npm install
```

### 2. Configurar variables de entorno
```bash
cp env.example .env
# Editar .env con tus valores
```

### 3. Ejecutar en desarrollo
```bash
npm run dev
```

### 4. Probar endpoints
```bash
# Health check
curl http://localhost:3000/health

# Obtener usuarios
curl http://localhost:3000/api/users

# Crear usuario
curl -X POST http://localhost:3000/api/users \
  -H "Content-Type: application/json" \
  -d '{"name":"Juan","email":"juan@example.com","age":30}'
```

## 🐳 Docker

### 1. Construir imagen
```bash
docker build -t mysql-nodejs-example:latest .
```

### 2. Ejecutar contenedor
```bash
docker run -p 3000:3000 \
  -e MYSQL_HOST=mysql.mysql.svc.cluster.local \
  -e MYSQL_USER=root \
  -e MYSQL_PASSWORD=mysqlpassword \
  -e MYSQL_DATABASE=mysqldb \
  mysql-nodejs-example:latest
```

### 3. Probar aplicación
```bash
curl http://localhost:3000/health
```

## ☸️ Kubernetes

### 1. Desplegar en Kubernetes
```bash
kubectl apply -f k8s/
```

### 2. Verificar despliegue
```bash
kubectl get pods -n mysql
kubectl get svc -n mysql
kubectl get ingress -n mysql
```

### 3. Probar aplicación
```bash
# Port forward
kubectl port-forward svc/mysql-nodejs-example 3000:3000 -n mysql

# Probar endpoints
curl http://localhost:3000/health
```

## 🔗 Endpoints de la API

### Endpoints Básicos
- `GET /` - Información de la API
- `GET /health` - Health check
- `GET /api-docs` - Documentación Swagger

### Endpoints de Usuarios
- `GET /api/users` - Obtener todos los usuarios
- `GET /api/users/:id` - Obtener usuario por ID
- `POST /api/users` - Crear nuevo usuario
- `PUT /api/users/:id` - Actualizar usuario
- `DELETE /api/users/:id` - Eliminar usuario

### Endpoints de Estadísticas
- `GET /api/stats` - Obtener estadísticas

## 📊 Ejemplos de Uso

### Crear Usuario
```bash
curl -X POST http://localhost:3000/api/users \
  -H "Content-Type: application/json" \
  -d '{
    "name": "Juan Pérez",
    "email": "juan@example.com",
    "age": 30
  }'
```

### Obtener Usuarios
```bash
curl http://localhost:3000/api/users
```

### Actualizar Usuario
```bash
curl -X PUT http://localhost:3000/api/users/1 \
  -H "Content-Type: application/json" \
  -d '{
    "name": "Juan Carlos Pérez",
    "age": 31
  }'
```

### Eliminar Usuario
```bash
curl -X DELETE http://localhost:3000/api/users/1
```

### Obtener Estadísticas
```bash
curl http://localhost:3000/api/stats
```

## 🔧 Configuración

### Variables de Entorno

| Variable | Descripción | Valor por Defecto |
|-----------|-------------|-------------------|
| `NODE_ENV` | Entorno de ejecución | `production` |
| `PORT` | Puerto del servidor | `3000` |
| `MYSQL_HOST` | Host de MySQL | `mysql.mysql.svc.cluster.local` |
| `MYSQL_PORT` | Puerto de MySQL | `3306` |
| `MYSQL_USER` | Usuario de MySQL | `root` |
| `MYSQL_PASSWORD` | Contraseña de MySQL | `mysqlpassword` |
| `MYSQL_DATABASE` | Base de datos | `mysqldb` |

### Configuración de MySQL

La aplicación espera que exista una tabla `users` con la siguiente estructura:

```sql
CREATE TABLE users (
  id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(255) NOT NULL,
  email VARCHAR(255) UNIQUE NOT NULL,
  age INT,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
);
```

## 🧪 Pruebas

### Ejecutar pruebas unitarias
```bash
npm test
```

### Ejecutar pruebas de integración
```bash
npm run test:integration
```

### Ejecutar todas las pruebas
```bash
npm run test:all
```

## 📈 Monitoreo

### Health Check
```bash
curl http://localhost:3000/health
```

### Métricas
```bash
curl http://localhost:3000/metrics
```

### Logs
```bash
kubectl logs -f deployment/mysql-nodejs-example -n mysql
```

## 🔒 Seguridad

### Rate Limiting
- 100 peticiones por IP cada 15 minutos
- Configurable via variables de entorno

### CORS
- Configurable via variables de entorno
- Por defecto permite todos los orígenes

### Helmet
- Headers de seguridad HTTP
- Configurable via variables de entorno

### Validación
- Validación de datos de entrada
- Sanitización automática

## 🚨 Troubleshooting

### Verificar conexión a MySQL
```bash
kubectl exec -it deployment/mysql-nodejs-example -n mysql -- \
  mysql -h mysql.mysql.svc.cluster.local -u root -p
```

### Verificar logs
```bash
kubectl logs -f deployment/mysql-nodejs-example -n mysql
```

### Verificar configuración
```bash
kubectl describe deployment mysql-nodejs-example -n mysql
```

### Verificar servicios
```bash
kubectl get svc -n mysql
kubectl describe svc mysql-nodejs-example -n mysql
```

## 📚 Recursos Adicionales

- [Node.js Documentation](https://nodejs.org/docs/)
- [Express Documentation](https://expressjs.com/)
- [MySQL Documentation](https://dev.mysql.com/doc/)
- [Docker Documentation](https://docs.docker.com/)
- [Kubernetes Documentation](https://kubernetes.io/docs/)
- [Swagger Documentation](https://swagger.io/docs/)

## 🤝 Contribuir

1. Fork el proyecto
2. Crea una rama para tu feature (`git checkout -b feature/AmazingFeature`)
3. Commit tus cambios (`git commit -m 'Add some AmazingFeature'`)
4. Push a la rama (`git push origin feature/AmazingFeature`)
5. Abre un Pull Request

## 📄 Licencia

Este proyecto está bajo la Licencia MIT. Ver el archivo [LICENSE](LICENSE) para más detalles.

---

**¡Tu aplicación Node.js con MySQL está lista para producción!** 🚀
