# Carpeta de Empresa · SURANT

> **Módulo:** Projecte Intermodular (PI) — 2.º ASIR  
> **Centro:** CIPFP Mislata  
> **Sprint:** 1 (Diseño de la empresa y arquitectura cloud inicial)  
> **Equipo:** Mauricio, Carlos, Daniel y Joel  
> **Fecha:** Octubre 2026  

---

## 📌 Visión General del Proyecto

**Surant** es una consultoría de continuidad de negocio y proveedora de servicios gestionados de escritorios virtuales (VDI) para pymes y autónomos en la Comunitat Valenciana. Su propósito principal es desacoplar los puestos de trabajo del local físico en zonas de riesgo de inundación mediante software libre (**IsardVDI** sobre KVM/Docker), copias de seguridad remotas (regla 3-2-1) y routers de contingencia 4G/5G, garantizando la recuperación de la actividad en 24-48 horas.

La presencia digital, portal de soporte y tienda web se implementan sobre una infraestructura cloud en **Amazon Web Services (AWS)** con arquitectura DMZ (subred pública con NGINX/WordPress y subred privada con MariaDB/DNS interno).

---

## 📂 Índice de Documentación del Sprint 1

La documentación de este sprint se encuentra dividida en dos entregables modulares:

| Archivo | Descripción y Contenido |
| :--- | :--- |
| **[`idea_empresa.md`](./idea_empresa.md)** | **Memoria oficial del guion del proyecto:**<br>• 1. Nombre y descripción de la empresa.<br>• 2. Problema y datos de mercado (DANA, obsolescencia Win10, brecha teletrabajo, ciberataques).<br>• 3. Propuesta de valor (consultoría + VDI).<br>• 4. Sostenibilidad y ODS (13, 11 y 12).<br>• 5. Digitalización del sector terciario (procesos, eficiencia y acceso).<br>• 6. Impacto ambiental y social.<br>• 10. Arquitectura de red en AWS (VPC DMZ en `eu-south-2`). |
| **[`modelo_negocio.md`](./modelo_negocio.md)** | **Viabilidad estratégica y financiera:**<br>• Segmentación de clientes y canales de distribución.<br>• Matriz de precios (planes Escritorio, Oficina y Gráfico).<br>• Estructura de costes operativos y técnicos.<br>• Lienzo del Modelo de Negocio (Business Model Canvas).<br>• Análisis comparativo (evolución del producto) y matriz DAFO. |

---

## 🛠️ Stack Tecnológico Base

* **Puestos de Trabajo Remotos:** IsardVDI (KVM/QEMU, Docker, visores SPICE/noVNC/RDP, Keycloak 2FA).
* **Hardware de Puesto:** Reutilización de equipos obsoletos como *thin clients* (economía circular / ODS 12).
* **Infraestructura Cloud (AWS):** VPC `10.0.0.0/16` en región España (`eu-south-2`):
  * *Subred pública (`10.0.1.0/24`):* Internet Gateway, NAT Gateway y servidor EC2 Web (NGINX + WordPress).
  * *Subred privada (`10.0.2.0/24`):* Servidor EC2 Interno (MariaDB + DNS interno Bind9/CoreDNS).
* **Políticas de Respaldo:** Imágenes AMI y snapshots EBS con cifrado KMS.

---

## 🗺️ Diagrama de Infraestructura Cloud Inicial

![Arquitectura AWS DMZ](./img/infraestructura_aws.png)