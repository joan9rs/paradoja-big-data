# Descarga los datos de vacunación del repositorio oficial de Bradley et al. (2021).
# Los datos electorales (g2016) vienen incluidos en el paquete ddi.

base <- "https://media.githubusercontent.com/media/vcbradley/ddc-vaccine-US/main/data/final/"
ficheros <- c("all_polls.csv", "benchmark_2021-05-26.csv")

dir.create("datos", showWarnings = FALSE)
for (f in ficheros) {
  destino <- file.path("datos", f)
  if (!file.exists(destino)) {
    download.file(paste0(base, f), destino, mode = "wb")
  }
}
