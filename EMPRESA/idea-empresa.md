# SURANT · Idea de empresa (Sprint 1)

**Fecha:** 22 oct 2026  
**Equipo:** Mauricio, Carlos, Daniel y Joel  
**Proyecto:** Projecte Intermodular (ASIR)

Surant es una consultoría informática que prepara a las pymes para seguir trabajando después de un desastre natural: les hacemos un plan de emergencia y lo dejamos funcionando con escritorios virtuales y copias fuera de la zona de riesgo. Este documento es el Sprint 1 del Projecte Intermodular: la idea de empresa siguiendo el guion de la profesora, el modelo de negocio y el diseño de la infraestructura en AWS.

---

## 1. Nombre y descripción de la empresa

* **Nombre:** Surant. En valenciano, «surant» significa «flotando». Es lo que queremos para nuestros clientes: que, pase lo que pase, su empresa siga a flote.
* **Eslogan:** "Pase lo que pase, tu empresa sigue a flote." Para las redes y la presentación: "Que no te pille el agua sin plan... SURANT".
* **Breve descripción:** Somos una consultoría de continuidad de negocio especializada en desastres naturales (inundaciones, incendios, temporales) para pymes y autónomos. Vamos a la empresa, analizamos sus riesgos y le hacemos un plan de emergencia a su medida: qué hacer antes, durante y después de un desastre para no perder los datos ni dejar de facturar. Para que ese plan funcione de verdad, lo dejamos montado con nuestra tecnología: escritorios virtuales personalizados, copias de seguridad fuera de la zona de riesgo y un router 4G/5G de emergencia.
* **Nuestro propósito:** Que una inundación no cierre ningún negocio más. Después de la DANA de 2024 vimos a muchas empresas de Valencia perderlo todo, no solo el local, también los datos, y queremos que eso no vuelva a pasar.

---

## 2. Problema o necesidad a resolver

El problema que hemos detectado es que las pymes no están preparadas para un desastre: no tienen plan de emergencia, todo su trabajo está en unos pocos ordenadores dentro del local y las copias (si las hay) están en el mismo sitio. Cuando llega el agua, se pierde todo a la vez.

### Qué problema hemos detectado

| Problema | El dato |
| :--- | :--- |
| **Desastres que paran empresas** | En los 68 municipios más afectados por la DANA había 48.722 empresas y 264.833 empleos (Cámara Valencia). Solo en comercio, unos 4.500 locales dañados y 1.800 graves (Deia). |
| **Empresas pequeñas sin informático** | El 54,6% de las empresas españolas no tiene asalariados y el 38,2% tiene de 1 a 9 (CifrasPyme): nadie se encarga de las copias ni de un plan B. |
| **Sin teletrabajo** | Solo el 21,2% de las microempresas deja teletrabajar (INE): si el local queda inutilizado, nadie puede trabajar. |
| **Ciberataques** | INCIBE gestionó 97.348 incidentes en 2024 y 31.540 afectaron a empresas, pymes y autónomos (INCIBE): un ransomware también es un "desastre". |

Lo que vimos en la DANA: negocios que tenían la copia de seguridad en un disco en la misma oficina, o en casa del dueño en el mismo pueblo, y la perdieron junto con los ordenadores. Sin facturas, sin clientes y sin contabilidad, muchos tardaron meses en volver a abrir.

### Por qué es importante resolverlo

* **Las pymes son casi toda la economía:** el 99,8% de las empresas y el 61,3% del empleo (Cifras Pyme).
* **Va a volver a pasar:** un estudio de la Universidad de Valladolid y AEMET calculó que el cambio climático hizo las lluvias de la DANA un 20% más intensas y amplió un 55% la zona con más de 180 mm (El Salto).
* **Un local se arregla, los datos no:** sin datos la empresa no puede facturar y los clientes se van a otra.
* **La ley lo pide:** el artículo 32 del RGPD obliga a poder recuperar rápido el acceso a los datos personales tras un incidente físico o técnico.

---

## 3. Propuesta de valor

Ofrecemos un plan de contingencia frente a emergencias hecho a medida para cada pyme y la tecnología para que ese plan funcione de verdad: si hay un desastre, la empresa sigue trabajando desde cualquier sitio con todos sus datos.

### Qué solución tecnológica ofrecemos

**El núcleo: la consultoría**
1. **Diagnóstico gratuito (30 minutos):** miramos en los mapas oficiales de zonas inundables (SNCZI y PATRICOVA) si el local está en zona de riesgo y vemos dónde tienen los ordenadores y las copias.
2. **Auditoría y Plan de Emergencia y Continuidad:** un documento a su medida, paso a paso: qué datos son críticos, a quién llamar, qué recuperar primero y cómo volver a trabajar en 24-48 horas.
3. **Simulacro anual:** cada año probamos el plan con ellos, como un simulacro de incendios, y lo actualizamos.

**El complemento: la tecnología que hace que el plan funcione**
4. **Escritorios virtuales:** el ordenador de cada trabajador funciona en nuestros servidores (software libre) y se abre desde el navegador. Si se inunda la oficina, se trabaja desde casa ese mismo día.
5. **Copias 3-2-1:** copia diaria automática y otra cifrada en la nube, en un centro de datos en España fuera de la zona de riesgo.
6. **Kit de emergencia:** router 4G/5G (o por satélite) que llevamos a la empresa para que tenga internet mientras se arregla la línea, y sus PC viejos reconvertidos en clientes ligeros.

### Qué la hace innovadora y diferente
* **Especialistas en desastres, no un informático más:** hacemos el plan y montamos la técnica probada con simulacros.
* **El plan no se queda en un cajón:** como los escritorios y las copias ya están fuera de la oficina, el plan se cumple solo.
* **Software libre y sin ataduras:** IsardVDI tiene licencia libre.
* **Cercanía:** somos de Valencia, vivimos la DANA de cerca y vamos en persona a la oficina del cliente.
* **Sostenible:** reaprovechamos los ordenadores viejos en vez de tirarlos.

---

## 4. Sostenibilidad y ODS

Nuestra empresa ayuda a cumplir tres ODS: 13, 11 y 12.

| ODS | Meta concreta | Cómo ayudamos nosotros |
| :--- | :--- | :--- |
| **ODS 13. Acción por el clima** | 13.1 Fortalecer la resiliencia y la capacidad de adaptación a los riesgos del clima y los desastres naturales. | Con el plan de emergencia y los simulacros, las pymes se preparan antes y se adaptan a ese riesgo. |
| **ODS 11. Ciudades y comunidades sostenibles** | 11.5 Reducir las pérdidas económicas causadas por los desastres... | Si los datos y los escritorios están fuera, la empresa vuelve a facturar en 24-48 h. Los negocios reabren antes. |
| **ODS 12. Producción y consumo responsables** | 12.5 Reducir los residuos mediante la prevención, la reutilización y el reciclado. | Con escritorios virtuales, un PC viejo sigue sirviendo como cliente ligero. Es economía circular. |

---

## 5. Digitalización del sector productivo

Digitalizamos el sector servicios de la Comunitat Valenciana.

### En qué sector se aplica
Nos centramos en negocios que dependen mucho de sus datos, principalmente en zonas inundables de la provincia de Valencia:
* **Servicios profesionales:** gestorías, asesorías, despachos de abogados e inmobiliarias.
* **Sanidad privada pequeña:** clínicas dentales, fisioterapia y veterinarias.
* **Comercio y talleres:** tiendas y talleres con la facturación en el PC del mostrador.

### Cómo la digitalización mejora ese sector

| Antes (oficina tradicional) | Después (con SURANT) |
| :--- | :--- |
| No hay plan: si pasa algo, se improvisa | Plan de emergencia por escrito y probado cada año |
| El trabajo vive en los PC del local | El trabajo vive en escritorios virtuales fuera de la oficina |
| Copias a mano en un disco, en la misma oficina | Copias automáticas diarias y otra en la nube, en otra zona |
| Solo se trabaja desde el local | Se trabaja desde cualquier sitio con internet |
| Cada PC se instala y actualiza a mano | Una plantilla común: se actualiza una vez para todos |
| Un PC viejo se tira | Un PC viejo sigue sirviendo como cliente ligero |

---

## 6. Impacto ambiental y social

* **Beneficios ambientales:** Menos basura electrónica (reaprovechando PCs como clientes ligeros), menos emisiones por fabricación de nuevos equipos, y menos consumo energético (un cliente ligero gasta <10 W frente a los >100 W de un PC normal).
* **Beneficios sociales:** Empleo que aguanta los desastres, recuperación rápida de las economías locales, fomento del teletrabajo/conciliación, y tranquilidad para el empresario.

---

## 7. A quién nos dirigimos, cómo nos relacionamos y distribución

### Sector y tipo de cliente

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

## 8. Lienzo del Modelo de Negocio

La idea clave: la consultoría abre la puerta y los escritorios virtuales pagan las facturas.

1. **Propuesta de valor:** Plan a medida, trabajo desde casa al momento, copias fuera de riesgo, internet de emergencia, reutilización de PCs.
2. **Clientes:** Pymes de servicios en zonas inundables.
3. **Socios clave:** Corredores de seguros, gestorías, AWS, IsardVDI, Operadoras 4G/5G, Gestores RAEE.
4. **Ingresos:**

| Servicio | Precio (orientativo) | Tipo de ingreso |
| :--- | :--- | :--- |
| Diagnóstico de riesgos | Gratis | Captación |
| Plan de Emergencia y Continuidad | 450 a 900 € | Pago único |
| Plan Continuidad (sin escritorios) | 49 €/mes | Recurrente |
| Escritorios virtuales | 25, 35 o 59 €/usuario/mes | Recurrente |
| Router de emergencia | Alquiler por días / Incluido | Recurrente o puntual |
| Tienda online | Hardware reacondicionado | Venta puntual |

5. **Estructura de costes:**

| Coste | Tipo |
| :--- | :--- |
| Nube AWS (servidores, copias, tráfico) | Variable |
| Sueldos de los técnicos | Fijo |
| Routers 4G/5G y tarjetas SIM | Fijo + variable |
| Desplazamientos | Variable |
| Seguro RC y gestoría | Fijo |
| Marketing | Fijo |
| Licencias Windows (si son necesarias) | Variable |

---

## 9. Validación de la idea: ¿es buena?

Quitamos el mini servidor físico en la oficina ("kit") como producto principal porque no soluciona el problema de fondo si el local se inunda.

### Por qué cambiamos el kit físico

| Característica | Solo consultoría | Kit físico (servidor en local) | Consultoría + escritorios virtuales (Elegido) |
| :--- | :--- | :--- | :--- |
| **¿Protege si se inunda?** | Solo si se cumple el plan | No del todo (se puede mojar) | Sí: el trabajo ya está fuera |
| **¿Cómo ganamos dinero?** | Un pago único | Venta con poco margen | Cuota mensual por trabajador |
| **¿Se usa cada día?** | No | Poco | Sí |
| **¿Podemos crecer?** | Difícil (muchas horas) | Difícil (viajes y averías) | Fácil (servidor escalable) |
| **Riesgo** | La gente olvida el desastre | Averías físicas | Dependencia de internet y la nube |

### DAFO
* **Fortalezas:** Especializados, plan+tecnología, software libre, perfil técnico (ASIR).
* **Debilidades:** Empresa nueva, pequeños, dependemos de internet/AWS.
* **Oportunidades:** Concienciación post-DANA, ODS, fin de Windows 10, leyes RGPD.
* **Amenazas:** Gigantes como MS/AWS, informáticos baratos, amnesia temporal del desastre.

---

## 10. Infraestructura en AWS (Sprint 1)

Usamos Amazon Web Services (AWS) con una arquitectura DMZ.

### Arquitectura VPC (10.0.0.0/16 - eu-south-2 España)
* **Subred Pública (10.0.1.0/24):** Con salida al Internet Gateway y NAT Gateway. Aloja el **Servidor web (EC2)** con Ubuntu + Docker + WordPress (portal y tienda).
* **Subred Privada (10.0.2.0/24):** Escondida sin IP pública. Aloja el **Servidor Interno (EC2)** con Ubuntu + Docker + MariaDB + DNS.

### Security Groups
| Servidor | Acepta tráfico de | Puertos |
| :--- | :--- | :--- |
| Servidor web | Cualquiera (0.0.0.0/0) | 80 (HTTP) y 443 (HTTPS) |
| Servidor web | IP del instituto | 22 (SSH) |
| Servidor interno | Solo SG del servidor web | Los necesarios para MariaDB y DNS |

**Copias de seguridad:** Regla 3-2-1 utilizando imágenes (AMI) y snapshots (EBS) de ambas instancias.

---

## Fuentes
* **Cámara Valencia:** Empresas de los 68 municipios más afectados por la DANA.
* **Deia:** Estimación de comercios dañados.
* **Ministerio de Industria:** Cifras Pyme, mayo 2025.
* **INE:** Uso de TIC en las empresas, 1.er trimestre de 2025.
* **INCIBE:** Balance de ciberseguridad 2024.
* **El Salto:** Estudio UVa y AEMET sobre el cambio climático y la DANA.
* **UNITAR / Projet Celsius / Computerworld:** Datos medioambientales y consumo.
* **SNCZI / PATRICOVA:** Mapas de riesgo.