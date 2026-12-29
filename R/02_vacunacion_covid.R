# Replicación de Bradley et al. (2021): primera dosis en adultos de EE. UU.
# De los datos publicados solo se usan n, la estimación y el efecto de diseño de
# cada encuesta, y la serie del CDC. El resto de magnitudes se recalcula aquí.

suppressPackageStartupMessages(library(dplyr))
library(ggplot2)

dir.create("figuras", showWarnings = FALSE)
dir.create("resultados", showWarnings = FALSE)
theme_set(theme_minimal(base_size = 12))
Sys.setlocale("LC_TIME", "C")
guardar <- function(nombre, p, ancho = 8, alto = 4.8) {
  ggsave(file.path("figuras", nombre), p, width = ancho, height = alto, dpi = 150, bg = "white")
}

N <- 255200373  # población adulta de EE. UU.
fin <- as.Date("2021-05-19")
colores <- c("Axios-Ipsos" = "#1f78b4", "Census Household Pulse" = "#ff7f00",
             "Delphi-Facebook" = "#e31a1c")

cdc <- read.csv("datos/benchmark_2021-05-26.csv") %>%
  mutate(date = as.Date(date)) %>%
  filter(source == "CDC_historical", state == "US", date <= fin) %>%
  distinct(date, real = pct_pop_vaccinated)

encuestas <- read.csv("datos/all_polls.csv") %>%
  mutate(end_date = as.Date(end_date)) %>%
  filter(pop == "US", study_name %in% names(colores), end_date <= fin) %>%
  distinct(study_name, end_date, n, estimacion = pct_vaccinated, deff) %>%
  inner_join(cdc, by = c("end_date" = "date")) %>%
  mutate(
    error = estimacion - real,
    sigma = sqrt(real * (1 - real)),
    escasez = sqrt((N - n) / n),
    ddc = error / (escasez * sigma),
    n_ponderado = n / deff,
    n_efectivo = (sigma / error)^2,
    n_efectivo_cap = pmin(n_efectivo, n_ponderado, na.rm = TRUE)
  ) %>%
  arrange(study_name, end_date)

stopifnot(!anyDuplicated(encuestas[c("study_name", "end_date")]))

ultimas <- encuestas %>%
  group_by(study_name) %>%
  slice_max(end_date, n = 1) %>%
  ungroup() %>%
  transmute(encuesta = study_name, fecha = end_date, n, error_pp = 100 * error, ddc, n_efectivo)

# Sensibilidad: ¿y si la cifra del CDC estuviera equivocada en un 5 % o un 10 %?
sensibilidad <- bind_rows(lapply(c(-0.10, -0.05, 0, 0.05, 0.10), function(e) {
  encuestas %>% transmute(study_name, end_date, e, r = real * (1 + e),
                          n_ef = r * (1 - r) / (estimacion - r)^2)
})) %>%
  group_by(study_name) %>%
  filter(end_date == max(end_date)) %>%
  summarise(minimo = min(n_ef), central = n_ef[e == 0], maximo = max(n_ef), .groups = "drop")

write.csv(ultimas, "resultados/vacunacion_mayo_2021.csv", row.names = FALSE)
write.csv(sensibilidad, "resultados/vacunacion_sensibilidad.csv", row.names = FALSE)
print(as.data.frame(ultimas), digits = 3)
print(as.data.frame(sensibilidad), digits = 3)

meses <- scale_x_date(date_breaks = "1 month",
  labels = function(d) c("ene", "feb", "mar", "abr", "may", "jun", "jul", "ago",
                         "sep", "oct", "nov", "dic")[as.integer(format(d, "%m"))])

guardar("vacunacion_estimaciones.png",
  ggplot() +
    geom_line(data = filter(cdc, date >= as.Date("2021-01-01")), aes(date, 100 * real), linewidth = 1.2) +
    geom_line(data = encuestas, aes(end_date, 100 * estimacion, colour = study_name)) +
    geom_point(data = encuestas, aes(end_date, 100 * estimacion, colour = study_name)) +
    scale_colour_manual(values = colores) + meses +
    labs(title = "La encuesta más pequeña es la que más acierta",
         subtitle = "Línea negra: dato real del CDC. Axios-Ipsos: unas 1.000 respuestas; Delphi-Facebook: unas 250.000",
         x = NULL, y = "% de adultos con al menos una dosis", colour = NULL) +
    theme(legend.position = "bottom", plot.subtitle = element_text(size = 9)))

guardar("vacunacion_n_efectivo.png",
  ggplot(encuestas, aes(end_date, n_efectivo_cap, colour = study_name)) +
    geom_hline(yintercept = 10, linetype = "dotted") +
    geom_line() + geom_point() +
    scale_y_log10() + scale_colour_manual(values = colores) + meses +
    labs(title = "250.000 respuestas que valen menos que 10",
         subtitle = "Tamaño de la muestra aleatoria que tendría el mismo error (escala logarítmica)",
         x = NULL, y = "Tamaño de muestra efectivo", colour = NULL) +
    theme(legend.position = "bottom"))
