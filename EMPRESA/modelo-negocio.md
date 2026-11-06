# SURANT · Modelo de Negocio

**Fecha:** 22 oct 2026
**Equipo:** Mauricio, Carlos, Daniel y Joel
**Proyecto:** Projecte Intermodular (ASIR)

Este documento detalla la estructura comercial, la clientela objetivo y la viabilidad del modelo de negocio de Surant.

---

## 1. A quién nos dirigimos, cómo nos relacionamos y distribución

### Sector y tipo de cliente

Nos dirigimos a pymes y autónomos del sector servicios en zonas con riesgo de inundación de Valencia.

| Tipo de cliente | Ejemplos | Qué le vendemos sobre todo |
| :--- | :--- | :--- |
| **Despachos y servicios profesionales** (Principal) | Gestorías, asesorías, abogados, inmobiliarias | Plan de emergencia + escritorios virtuales. |
| **Sanidad privada pequeña** | Clínicas dentales, fisios, veterinarias | Plan + copias 3-2-1 (Datos de pacientes, RGPD). |
| **Comercios y talleres** | Tiendas, talleres, pequeñas distribuidoras | Plan + copias + router de emergencia. |
| **Empresas afectadas por la DANA** | Cualquiera en l'Horta Sud o la Ribera | Están muy concienciadas; les ayudamos a prevenir. |

### Cómo nos relacionamos y distribución
* **Relación:** Diagnóstico gratuito, técnico asignado presencial, simulacro anual, portal de clientes y alertas meteorológicas.
* **Distribución:** Venta directa en polígonos, acuerdos con gestorías y asociaciones, charlas en Cámaras de Comercio, corredores de seguros y redes sociales.

---

## 2. Lienzo del Modelo de Negocio

La idea clave: la consultoría abre la puerta y los escritorios virtuales pagan las facturas.

1. **Propuesta de valor:** Plan a medida, trabajo desde casa al momento, copias fuera de riesgo, internet de emergencia, reutilización de PCs.
2. **Clientes:** Pymes de servicios en zonas inundables de Valencia, afectados por la DANA.
3. **Socios clave:** Corredores de seguros, gestorías y asociaciones, Cámara Valencia y ayuntamientos, AWS (nube y copias), IsardVDI, Operadoras 4G/5G, Gestores de residuos (RAEE).
4. **Actividades clave:** Diagnósticos y auditorías, planes de emergencia, simulacros, mantener la nube y soporte técnico.
5. **Recursos clave:** Técnicos de ASIR, plantilla del plan de emergencia, nube en AWS, IsardVDI y copias, routers 4G/5G, mapas de riesgo (SNCZI/PATRICOVA).
6. **Ingresos:**

| Servicio | Precio (orientativo) | Tipo de ingreso |
| :--- | :--- | :--- |
| Diagnóstico de riesgos | Gratis | Captación |
| Plan de Emergencia y Continuidad | 450 a 900 € | Pago único |
| Plan Continuidad (sin escritorios) | 49 €/mes | Recurrente |
| Escritorios virtuales | 25, 35 o 59 €/usuario/mes | Recurrente |
| Router de emergencia | Alquiler por días / Incluido | Recurrente o puntual |
| Tienda online | Hardware reacondicionado | Venta puntual |

7. **Estructura de costes:**

| Coste | Tipo |
| :--- | :--- |
| Nube AWS (servidores, copias, tráfico) | Variable |
| Sueldos de los técnicos | Fijo |
| Routers 4G/5G y tarjetas SIM | Fijo + variable |
| Desplazamientos a oficinas | Variable |
| Seguro RC y gestoría | Fijo |
| Marketing: web, redes y charlas | Fijo |
| Licencias Windows (si son necesarias) | Variable |

![alt text](./img/lienzo_modelo_negocio.png)

---

## 3. Validación de la idea: ¿es buena?

Inicialmente consideramos vender un mini servidor físico en la oficina del cliente ("kit"), pero lo descartamos como producto principal porque no soluciona el problema de fondo si el local se inunda.

### Por qué cambiamos el kit físico a Escritorios Virtuales

| Característica | Solo consultoría | Kit físico (servidor en local) | Consultoría + escritorios virtuales (Elegido) |
| :--- | :--- | :--- | :--- |
| **¿Protege si se inunda?** | Solo si se cumple el plan | No del todo (se puede mojar) | Sí: el trabajo ya está fuera |
| **¿Cómo ganamos dinero?** | Un pago único | Venta con poco margen | Cuota mensual por trabajador |
| **¿Se usa cada día?** | No | Poco | Sí |
| **¿Podemos crecer?** | Difícil (muchas horas) | Difícil (viajes y averías) | Fácil (servidor escalable) |
| **Riesgo** | La gente olvida el desastre | Averías físicas | Dependencia de internet y la nube |

### Análisis DAFO
* **Fortalezas (Internas):** Especializados en desastres, plan y tecnología juntos, software libre, perfil técnico (ASIR), arraigo local (vivimos la DANA).
* **Debilidades (Internas):** Empresa nueva sin nombre, equipo pequeño, dependencia de la conexión a internet del cliente y de los costes de AWS.
* **Oportunidades (Externas):** Concienciación post-DANA en las pymes, ODS en auge, fin de soporte de Windows 10 (renovación de equipos), cumplimiento normativo (RGPD).
* **Amenazas (Externas):** Competencia de gigantes como Microsoft 365 / Amazon, informáticos locales tradicionales (más baratos), pérdida de memoria de la catástrofe con el tiempo, riesgo de sufrir un ciberataque nosotros mismos.