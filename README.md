<div align="center">

# 🚦 Gráficos de Accidentes de Madrid

_Análisis y visualización en R de los accidentes de tráfico de la ciudad de Madrid: 9 gráficos distintos (barras, mapa geográfico, calendario de calor, treemap...) a partir de datos abiertos del Ayuntamiento._

[![R](https://img.shields.io/badge/R-4.x-276DC3?logo=r)]()
[![ggplot2](https://img.shields.io/badge/ggplot2-visualización-1a9850)]()
[![sf](https://img.shields.io/badge/sf-datos%20geoespaciales-orange)]()

</div>

---

## 📖 Índice

- [Descripción](#-descripción)
- [Gráficos generados](#-gráficos-generados)
- [Requisitos](#-requisitos)
- [Instalación](#-instalación)
- [Uso](#%EF%B8%8F-uso-importante)
- [Sobre los datos](#%EF%B8%8F-sobre-los-datos)
- [Estructura del proyecto](#-estructura-del-proyecto)
- [Tecnologías](#-tecnologías)
- [Autoría](#-autoría)
- [Licencia](#-licencia)

---

## 🧭 Descripción

Este proyecto parte del conjunto de datos de **accidentes de tráfico de la ciudad de Madrid** (Portal de Datos Abiertos del Ayuntamiento de Madrid) y, mediante un único script en R (`Proyecto.R`), lo limpia, lo transforma y genera **9 visualizaciones** distintas con `ggplot2`: desde gráficos estadísticos clásicos (barras, histograma, boxplot) hasta un mapa geográfico real de Madrid con los distritos y la ubicación de cada accidente.

## 📊 Gráficos generados

1. **Barras horizontales** — número de accidentes por distrito
2. **Histograma** — distribución de accidentes por hora del día
3. **Gráfico de sectores** — los 7 tipos de accidente más comunes
4. **Violín + boxplot** — distribución horaria de accidentes por día de la semana
5. **Mapa de Madrid** — accidentes geolocalizados sobre los distritos, coloreados por condición climática
6. **Boxplot** — distribución horaria de accidentes por distrito
7. **Calendario de calor** — intensidad diaria de accidentes, agrupada por mes
8. **Área polar (radar)** — accidentes por día de la semana y clima
9. **Treemap** — concentración de accidentes por distrito

## ✅ Requisitos

- [R](https://cran.r-project.org/) 4.x
- Se recomienda **RStudio**, ya que facilita ejecutar el script bloque a bloque y ver cada gráfico en el visor
- Conexión a internet (el gráfico del mapa descarga el shapefile de distritos directamente desde el Geoportal de Madrid)
- En Linux, el paquete `sf` necesita las librerías de sistema **GDAL**, **GEOS** y **PROJ** instaladas antes de poder compilarse desde R

## ⚙️ Instalación

Clona el repositorio:

```bash
git clone https://github.com/davidfdez226/Graficos_Accidentes_Madrid.git
cd Graficos_Accidentes_Madrid
```

Abre `Proyecto.R` en RStudio (o en tu editor de R favorito) e instala los paquetes necesarios. El propio script instala automáticamente `sf`, `ggplot2` y `treemapify` si no los tienes, pero conviene tener también estos ya instalados:

```r
install.packages(c("dplyr", "lubridate", "tidyr", "stringr"))
```

## ▶️ Uso (¡importante!)

Este script **no está pensado para ejecutarse de un tirón de arriba a abajo**. Su funcionamiento correcto es:

1. **Ejecuta primero todo el bloque de carga y preparación de datos** (desde `#### CARGA ####` hasta justo antes de `#### GRÁFICOS ####`). Este paso es obligatorio: genera los data frames (`accidentes`, `accidentes_rellenos`, `datos_calendario`, `datos_radar`, `datos_boxplot`, `resumen_accidentes`...) que usan todos los gráficos posteriores.
2. **Ejecuta los gráficos de uno en uno**, seleccionando cada bloque (`ggplot(...)`) y lanzándolo por separado (en RStudio, `Ctrl+Enter` / `Cmd+Enter` sobre el bloque). Ningún gráfico se guarda a archivo: si ejecutas todo el script seguido, cada gráfico nuevo sustituye al anterior en el visor y solo verás el último.

> 💡 El gráfico nº 5 (mapa de Madrid) tarda algo más porque descarga el shapefile de distritos desde el Geoportal de Madrid en el momento de ejecutarse.

## 🗺️ Sobre los datos

El script trabaja sobre `accidentes.csv` (separado por `;`, codificación UTF-8), con columnas como `distrito`, `fecha`, `hora`, `tipo_accidente`, `tipo_vehiculo`, `lesividad`, la condición climática y las coordenadas UTM del accidente. Como parte de la limpieza, se eliminan duplicados, se quitan tildes de los campos de texto y se rellenan valores nulos con etiquetas como *"Desconocido"* o *"Sin especificar"*.

## 🗂️ Estructura del proyecto

```
Graficos_Accidentes_Madrid/
├── Proyecto.R        # Script principal: carga, limpieza y los 9 gráficos
├── accidentes.csv     # Dataset de accidentes de tráfico de Madrid
└── madrid_map/         # Shapefiles de los distritos de Madrid (para el mapa)
```

## 🛠️ Tecnologías

| Herramienta | Uso en el proyecto |
|---|---|
| [R](https://www.r-project.org/) | Lenguaje del proyecto |
| [ggplot2](https://ggplot2.tidyverse.org/) | Generación de todos los gráficos |
| [dplyr](https://dplyr.tidyverse.org/) / [tidyr](https://tidyr.tidyverse.org/) | Limpieza y transformación de datos |
| [lubridate](https://lubridate.tidyverse.org/) | Procesado de fechas |
| [stringr](https://stringr.tidyverse.org/) | Manejo de texto (ajuste de etiquetas) |
| [sf](https://r-spatial.github.io/sf/) | Datos geoespaciales y mapa de distritos |
| [treemapify](https://wilkox.org/treemapify/) | Gráfico de treemap |

## ✍️ Autoría

Desarrollado por **[David Fernández](https://github.com/davidfdez226)**.

## 📄 Licencia

Este repositorio no especifica actualmente una licencia. Si quieres que el proyecto pueda reutilizarse libremente, considera añadir un archivo `LICENSE` (por ejemplo, con la [licencia MIT](https://choosealicense.com/licenses/mit/)).
