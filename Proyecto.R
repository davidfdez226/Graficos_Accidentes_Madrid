if (!require("sf")) install.packages("sf")
if (!require("ggplot2")) install.packages("ggplot2")
if (!require("treemapify")) install.packages("treemapify") # Añadido para el treemap

# Cargar librerías

library(ggplot2)
library(dplyr)
library(lubridate) # Para fechas
library(tidyr) # Para replace_na
library(stringr) # Nueva librería para ajustar texto
library(sf)
library(treemapify)

#### CARGA ####

accidentes_sucio <- read.csv("accidentes.csv", 
                             sep = ";", 
                             fileEncoding = "UTF-8", 
                             check.names = FALSE)

# Función auxiliar para quitar tildes usando R Base (convierte a formato ASCII ignorando tildes)
quitar_tildes <- function(texto) {
  iconv(texto, to = "ASCII//TRANSLIT")
}

accidentes <- accidentes_sucio %>%
  distinct() %>%
  rename(clima_col = 9) %>%
  mutate(
    distrito = quitar_tildes(distrito),
    clima_col = quitar_tildes(clima_col),
    tipo_vehiculo = quitar_tildes(tipo_vehiculo),
    lesividad = quitar_tildes(lesividad),
    tipo_accidente = quitar_tildes(tipo_accidente)
  )

#### ANTES DE GRÁFICOS ####

# Rellenar nulos
accidentes_rellenos <- accidentes %>%
  mutate(
    clima_col = ifelse(is.na(clima_col) | clima_col == "", "Desconocido", clima_col),
    tipo_vehiculo = ifelse(is.na(tipo_vehiculo) | tipo_vehiculo == "", "No asignado", tipo_vehiculo),
    lesividad = ifelse(is.na(lesividad) | lesividad == "", "Sin especificar", lesividad),
    hora = ifelse(is.na(hora) | hora == "", "00:00:00", hora)
  ) %>%
  filter(!is.na(coordenada_x_utm), !is.na(coordenada_y_utm))

# Extraer la hora correctamente sin el aviso de coerción
accidentes_rellenos <- accidentes_rellenos %>%
  mutate(hora_num = as.numeric(gsub(":.*", "", hora)))

# Contar accidentes por distrito
accidentes_distrito <- accidentes %>%
  count(distrito)

# Renombrar fecha
colnames(accidentes)[2] <- "fecha_original"

# Procesamiento del calendario
datos_calendario <- accidentes %>%
  mutate(fecha_limpia = dmy(fecha_original)) %>%
  filter(!is.na(fecha_limpia)) %>%
  group_by(fecha_limpia) %>%
  summarise(total = n(), .groups = 'drop') %>%
  mutate(
    semana = isoweek(fecha_limpia),
    dia_num = wday(fecha_limpia, week_start = 1),
    dia_semana = factor(dia_num, levels = 1:7, 
                        labels = c("Lun", "Mar", "Mié", "Jue", "Vie", "Sáb", "Dom")),
    mes = month(fecha_limpia, label = TRUE, abbr = FALSE),
    anio = year(fecha_limpia)
  )

# Procesamiento área polar
datos_radar <- accidentes %>%
  # Convertir fecha y extraer día
  mutate(fecha_dt = dmy(fecha_original)) %>%
  filter(!is.na(fecha_dt)) %>%
  mutate(dia_num = wday(fecha_dt, week_start = 1)) %>%
  
  # Mapeo de días
  mutate(dia_nombre = factor(dia_num, 
                             levels = 1:7, 
                             labels = c("Lun", "Mar", "Mié", "Jue", "Vie", "Sáb", "Dom"))) %>%
  mutate(clima_col = ifelse(is.na(clima_col) | clima_col == "", "Desconocido", clima_col)) %>%
  group_by(dia_nombre, clima_col) %>%
  summarise(total = n(), .groups = 'drop')

# Preparación boxplot
datos_boxplot <- accidentes %>%
  filter(!is.na(hora) & hora != "") %>%
  # SOLUCIÓN DE LA HORA APLICADA AQUÍ TAMBIÉN
  mutate(hora_num = as.numeric(gsub(":.*", "", hora))) %>%
  group_by(distrito) %>%
  filter(n() > 10) %>% 
  ungroup()

# Tipos de Accidentes más comunes
resumen_accidentes <- accidentes %>%
  group_by(tipo_accidente) %>%
  summarise(conteo = n()) %>%
  arrange(desc(conteo)) %>%
  slice_head(n = 7) %>% # Tomamos los 7 principales para que sea estético
  mutate(porcentaje = conteo / sum(conteo) * 100,
         label = paste0(round(porcentaje, 1), "%"))

#### GRÁFICOS ####

# Gráfico de barras

ggplot(accidentes_distrito, aes(x = reorder(distrito, n), y = n)) +
  geom_col(fill = "#2C7FB8", width = 0.7) +
  coord_flip() +
  labs(
    title = "Número de accidentes por distrito",
    x = "Distrito",
    y = "Número de accidentes"
  ) +
  theme_minimal(base_size = 13) +
  theme(
    plot.title = element_text(face = "bold"),
    axis.text.y = element_text(size = 10)
  )

# Histograma
ggplot(accidentes_rellenos, aes(x = hora_num)) + # Cambiado hora_numerica a hora_num
  geom_histogram(
    binwidth = 1,
    fill = "red",
    color = "white",
    boundary = 0
  ) +
  scale_x_continuous(breaks = 0:23, limits = c(0, 24)) +
  labs(
    title = "Distribución de accidentes por hora",
    x = "Hora del día (0-23)",
    y = "Frecuencia de accidentes"
  ) +
  theme_minimal()


# Gráfico Sectores
ggplot(resumen_accidentes, aes(x = "", y = porcentaje, fill = tipo_accidente)) +
  geom_bar(stat = "identity", width = 1, color = "white") +
  coord_polar("y", start = 0) +
  scale_fill_brewer(palette = "Dark2") + 
  theme_void() +
  labs(title = "Siniestralidad por Tipo de Accidente",
       fill = "Categoría") +
  theme(
    plot.title = element_text(hjust = 0.5, size = 16, face = "bold", color = "#1a1a1a"),
    legend.position = "right"
  ) +
  geom_text(aes(label = paste0(round(porcentaje), "%")), 
            position = position_stack(vjust = 0.5), 
            color = "white", fontface = "bold")

# Gráfico violines
colnames(accidentes)[2] <- "fecha_raw"
colnames(accidentes)[3] <- "hora_raw"

accidentes_listos <- accidentes %>%
  mutate(
    fecha_dt = dmy(fecha_raw),
    dia_num = wday(fecha_dt, week_start = 1),
    dia_nombre = factor(dia_num, levels = 1:7, 
                        labels = c("Lun", "Mar", "Mié", "Jue", "Vie", "Sáb", "Dom")),
    # Usando la hora_raw porque renombramos la columna arriba
    hora_num = as.numeric(gsub(":.*", "", hora_raw))
  ) %>%
  filter(!is.na(dia_nombre), !is.na(hora_num))

ggplot(accidentes_listos, aes(x = dia_nombre, y = hora_num, fill = dia_nombre)) +
  geom_violin(trim = FALSE, alpha = 0.8, color = "white", size = 0.4) +
  geom_boxplot(width = 0.1, color = "white", outlier.shape = NA, alpha = 0.5) +
  
  scale_fill_viridis_d(option = "plasma") +
  theme_minimal() +
  labs(
    title = "DISTRIBUCIÓN HORARIA POR DÍA",
    subtitle = "Comparativa de la densidad de accidentes según la hora y el día",
    x = "Día de la Semana",
    y = "Hora del Día (0-23h)"
    # Eliminamos el parámetro 'fill' aquí porque ya no habrá leyenda
  ) +
  theme(
    plot.background = element_rect(fill = "#0a0a0a", color = NA),
    plot.margin = margin(t = 40, r = 20, b = 20, l = 20, unit = "pt"),
    plot.title = element_text(color = "white", face = "bold", size = 20, hjust = 0.5),
    plot.subtitle = element_text(color = "gray80", size = 12, hjust = 0.5, margin = margin(b = 25)),
    
    legend.position = "none", 
    
    axis.text = element_text(color = "white"),
    axis.title = element_text(color = "gray70"),
    panel.grid.major = element_line(color = "#333333", size = 0.2),
    panel.grid.minor = element_blank()
  )

# MAPA MADRID

# Preparación Mapa
temp_zip <- tempfile()
download.file("https://geoportal.madrid.es/fsdescargas/IDEAM_WBGEOPORTAL/LIMITES_ADMINISTRATIVOS/Distritos/Distritos.zip", temp_zip)
unzip(temp_zip, exdir = "madrid_map")
mapa_madrid <- read_sf("madrid_map/Distritos.shp")

# Procesamiento de datos geográficos
accidentes_geo <- accidentes %>%
  filter(!is.na(coordenada_x_utm), !is.na(coordenada_y_utm)) %>%
  st_as_sf(coords = c("coordenada_x_utm", "coordenada_y_utm"), crs = 25830) %>%
  st_transform(st_crs(mapa_madrid)) %>%
  mutate(clima_col = case_when(
    str_detect(clima_col, "Despejado") ~ "Despejado",
    str_detect(clima_col, "Lluvia") ~ "Lluvia",
    clima_col == "" | is.na(clima_col) ~ "Sin datos",
    TRUE ~ clima_col
  )) %>%
  # EL TRUCO ESTÁ AQUÍ:
  # 1. Filtramos los que NO son "Sin datos"
  filter(clima_col != "Sin datos") %>%
  # 2. Re-convertimos a factor para "olvidar" el nivel "Sin datos" que ya no está
  mutate(clima_col = droplevels(factor(clima_col)))

# Mapa optimizado
mapa_final_perfecto <- ggplot() +
  # Fondo de distritos
  geom_sf(data = mapa_madrid, fill = "#1a1a1a", color = "#333333", size = 0.2) +
  
  # Puntos de accidentes
  geom_sf(data = accidentes_geo, aes(color = clima_col), size = 0.2, alpha = 0.4) +
  
  scale_color_brewer(palette = "Set1", drop = FALSE) +
  
  # Aumentamos el tamaño en la leyenda
  guides(color = guide_legend(override.aes = list(size = 5, alpha = 1))) +
  
  theme_void() + 
  labs(
    title = "MAPA CRÍTICO DE SINIESTRALIDAD EN MADRID",
    subtitle = str_wrap("Distribución geográfica de accidentes basada en la trama urbana oficial y condiciones climáticas", width = 60),
    color = "Condición Clima:"
  ) +
  theme(
    plot.background = element_rect(fill = "black", color = NA),
    
    # REDUCIMOS LOS MÁRGENES PARA QUE EL MAPA OCUPE MÁS ESPACIO
    # Dejamos un margen pequeño (0.5cm) en lugar de 1.5cm
    plot.margin = margin(0.5, 0.5, 0.5, 0.5, "cm"),
    
    # Mantenemos el centrado del texto
    plot.title.position = "plot",
    plot.subtitle.position = "plot",
    plot.title = element_text(color = "white", face = "bold", size = 18, hjust = 0.5, margin = margin(b = 10)),
    plot.subtitle = element_text(color = "gray80", size = 11, hjust = 0.5, margin = margin(t = 5, b = 20)),
    
    legend.position = "right",
    legend.text = element_text(color = "white", size = 9),
    legend.title = element_text(color = "white", face = "bold", size = 10),
    legend.key = element_rect(fill = "black")
  )

# Si al imprimir sigue viéndose cortado, prueba a usar esta línea que expande el área de dibujo:
print(mapa_final_perfecto + coord_sf(expand = TRUE))

# BOXPLOT

ggplot(datos_boxplot, aes(x = reorder(distrito, hora_num, FUN = median), y = hora_num, fill = distrito)) +
  geom_boxplot(outlier.colour = "red", outlier.shape = 1, alpha = 0.7) +
  # Invertimos los ejes para que los nombres de los distritos se lean bien
  coord_flip() +
  # Usamos la paleta Dark2 que te gustó antes
  scale_fill_viridis_d(option = "magma") + 
  theme_minimal() +
  labs(
    title = "Distribución Horaria de Accidentes por Distrito",
    subtitle = "La línea central indica la hora mediana de los sucesos",
    x = "Distrito",
    y = "Hora del día (0-23h)"
  ) +
  theme(
    legend.position = "none",
    panel.grid.minor = element_blank(),
    plot.title = element_text(face = "bold", size = 16),
    axis.text.y = element_text(size = 9)
  )

# GRÁFICO CALENDARIO
ggplot(datos_calendario, aes(x = semana, y = dia_semana, fill = total)) +
  geom_tile(color = "#1a1a1a", size = 0.5) +
  facet_wrap(~mes, scales = "free_x", ncol = 3) +
  scale_fill_viridis_c(option = "inferno", name = "Accidentes") +
  theme_minimal() +
  labs(
    title = "INTENSIDAD DIARIA DE ACCIDENTES EN MADRID",
    subtitle = "Mapa de calor temporal por meses",
    x = "Número de semana", y = ""
  ) +
  theme(
    plot.background = element_rect(fill = "#0a0a0a", color = NA),
    panel.grid = element_blank(),
    strip.text = element_text(color = "white", face = "bold", size = 10),
    plot.title = element_text(color = "white", size = 18, face = "bold", hjust = 0.5),
    plot.subtitle = element_text(color = "gray70", hjust = 0.5),
    axis.text = element_text(color = "gray70"),
    legend.position = "bottom",
    legend.title = element_text(color = "white"),
    legend.text = element_text(color = "white")
  )

# GRÁFICO ÁREA POLAR
area_polar <- ggplot(datos_radar, aes(x = dia_nombre, y = total, fill = clima_col)) +
  geom_col(width = 1, color = "#1a1a1a", size = 0.1) + 
  coord_polar(start = -pi/7) + 
  scale_fill_brewer(palette = "Set1") + 
  theme_minimal() +
  labs(
    title = "RADAR DE SINIESTRALIDAD",
    subtitle = str_wrap("Accidentes por clima y día en Madrid", width = 40),
    fill = "Clima"
  ) +
  theme(
    plot.background = element_rect(fill = "#0a0a0a", color = NA),
    panel.grid = element_line(color = "#333333", size = 0.2),
    plot.title = element_text(color = "white", face = "bold", size = 16, hjust = 0.5),
    plot.subtitle = element_text(color = "gray80", size = 11, hjust = 0.5),
    axis.text.x = element_text(color = "cyan", fontface = "bold", size = 11),
    axis.text.y = element_blank(),
    legend.position = "right",
    legend.text = element_text(color = "white", size = 9),
    legend.title = element_text(color = "white", face = "bold", size = 10),
    plot.margin = margin(0.5, 0.5, 0.5, 0.5, "cm")
  )

print(area_polar)

# TREEMAP
# Agrupamos por distrito
datos_tree <- accidentes %>%
  group_by(distrito) %>%
  summarise(total = n(), .groups = 'drop')

# 2. Creamos el gráfico con leyenda visible
ggplot(datos_tree, aes(area = total, fill = total, label = distrito)) +
  geom_treemap(layout = "squarified") +
  # Etiquetas blancas centradas que crecen según el espacio
  geom_treemap_text(colour = "white", place = "centre", grow = TRUE, reflow = TRUE) +
  
  # Escala de colores (Viridis Plasma) con título para la leyenda
  scale_fill_viridis_c(option = "plasma", name = "Nº Accidentes") +
  
  labs(
    title = "CONCENTRACIÓN DE ACCIDENTES POR DISTRITO",
    subtitle = "El tamaño y el color indican el volumen de siniestralidad",
    caption = "Fuente: Datos Abiertos Ayuntamiento de Madrid"
  ) +
  theme_minimal() +
  theme(
    plot.background = element_rect(fill = "#0a0a0a", color = NA),
    plot.title = element_text(color = "white", face = "bold", size = 18, hjust = 0.5),
    plot.subtitle = element_text(color = "gray80", size = 11, hjust = 0.5, margin = margin(b = 15)),
    plot.caption = element_text(color = "gray50", size = 8),
    
    # ACTIVAMOS LA LEYENDA
    legend.position = "right",
    legend.title = element_text(color = "white", face = "bold"),
    legend.text = element_text(color = "white"),
    # Margen superior para que el título respire
    plot.margin = margin(20, 10, 10, 10, "pt")
  )