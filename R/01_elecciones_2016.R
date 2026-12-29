# Replicación de Meng (2018): voto a Trump en 2016 según el CCES, por estado.
# Incluye dos análisis complementarios: indecisos y orientación partidista.

library(ddi)
suppressPackageStartupMessages(library(dplyr))
library(tidyr)
library(ggplot2)

dir.create("figuras", showWarnings = FALSE)
dir.create("resultados", showWarnings = FALSE)
theme_set(theme_minimal(base_size = 12))
guardar <- function(nombre, p, ancho = 8, alto = 4.8) {
  ggsave(file.path("figuras", nombre), p, width = ancho, height = alto, dpi = 150, bg = "white")
}

data(g2016)

swing <- c("FL", "IA", "MI", "OH", "PA", "WI",
           "NH", "MN", "NV", "ME", "AZ", "NC", "CO", "GA")
democratas <- c("CA", "NY", "IL", "NJ", "MA", "MD", "CT", "RI", "VT", "HI",
                "WA", "OR", "DE", "DC", "NM", "VA")
colores <- c("Sólido Demócrata" = "#2166ac", "Swing" = "#1a9850",
             "Sólido Republicano" = "#b2182b")

# mu: voto real; muhat: estimación sin ponderar; N: participación; n: votantes validados
g <- g2016 %>%
  mutate(
    rho = ddc(mu = pct_djt_voters, muhat = cces_pct_djt_vv, N = tot_votes, n = cces_n_vv),
    rho_alt = ddc(mu = pct_djt_voters, muhat = cces_pct_djtrund_vv, N = tot_votes, n = cces_n_vv),
    z_rel = rho * sqrt(tot_votes - 1),
    z_ingenuo = (cces_pct_djt_vv - pct_djt_voters) /
      sqrt(cces_pct_djt_vv * (1 - cces_pct_djt_vv) / cces_n_vv),
    grupo = factor(case_when(st %in% swing ~ "Swing",
                             st %in% democratas ~ "Sólido Demócrata",
                             TRUE ~ "Sólido Republicano"), levels = names(colores))
  )

ajuste <- lm(log(abs(z_rel)) ~ log(tot_votes), data = g)
ajuste_alt <- lm(log(abs(rho_alt * sqrt(tot_votes - 1))) ~ log(tot_votes), data = g)

resumen <- tibble(
  metrica = c("d.d.c. media", "2 errores típicos", "Estados con d.d.c. negativa",
              "d.d.i.", "Pendiente beta", "Error típico de beta",
              "Estados dentro de |Z| <= 2",
              "d.d.c. media (con indecisos)", "Estados negativos (con indecisos)",
              "Pendiente beta (con indecisos)"),
  valor = c(mean(g$rho), 2 * sd(g$rho) / sqrt(nrow(g)), sum(g$rho < 0),
            mean(g$rho^2), coef(ajuste)[2], summary(ajuste)$coefficients[2, 2],
            sum(abs(g$z_ingenuo) <= 2),
            mean(g$rho_alt), sum(g$rho_alt < 0), coef(ajuste_alt)[2])
)
por_grupo <- g %>%
  group_by(grupo) %>%
  summarise(estados = n(), ddc_media = mean(rho), dos_ee = 2 * sd(rho) / sqrt(n()), .groups = "drop")

write.csv(resumen, "resultados/elecciones_resumen.csv", row.names = FALSE)
write.csv(por_grupo, "resultados/elecciones_por_grupo.csv", row.names = FALSE)
print(as.data.frame(resumen), digits = 3)
print(as.data.frame(por_grupo), digits = 3)

guardar("elecciones_histograma.png",
  ggplot(g, aes(rho)) +
    geom_histogram(bins = 15, fill = "#b2182b", colour = "white") +
    geom_vline(xintercept = mean(g$rho), linetype = "dashed") +
    geom_vline(xintercept = 0, linetype = "dotted") +
    labs(title = "La encuesta infraestima a Trump en casi todos los estados",
         x = "Correlación de defecto de datos (d.d.c.)", y = "Estados"))

guardar("elecciones_paradoja.png",
  ggplot(g, aes(tot_votes, z_ingenuo, colour = grupo)) +
    annotate("rect", xmin = 0.9 * min(g$tot_votes), xmax = 1.1 * max(g$tot_votes),
             ymin = -2, ymax = 2, alpha = 0.15) +
    geom_hline(yintercept = 0, linewidth = 0.3) +
    geom_point(size = 2.2) +
    scale_x_log10(labels = function(x) format(x, big.mark = ".", decimal.mark = ",",
                                              scientific = FALSE, trim = TRUE)) +
    scale_colour_manual(values = colores) +
    labs(title = "Cuanto mayor es el estado, más se aleja la estimación",
         subtitle = "Banda gris: donde debería caer casi todo si no hubiera sesgo (|Z| <= 2)",
         x = "Participación del estado (escala logarítmica)", y = "Error en errores típicos (Z)",
         colour = NULL) +
    theme(legend.position = "bottom"))

guardar("elecciones_regresion.png",
  ggplot(g, aes(log(tot_votes), log(abs(z_rel)))) +
    geom_smooth(method = "lm", formula = y ~ x, se = FALSE, colour = "black", linewidth = 0.7) +
    geom_point(aes(colour = grupo), size = 2.2) +
    scale_colour_manual(values = colores) +
    labs(title = sprintf("Pendiente estimada: %s (0,5 indica sesgo de selección; 0, ausencia)",
                         sub(".", ",", sprintf("%.2f", coef(ajuste)[2]), fixed = TRUE)),
         x = "log N", y = "log |Z|", colour = NULL) +
    theme(legend.position = "bottom"))

guardar("elecciones_indecisos.png",
  g %>% select(rho, rho_alt) %>%
    pivot_longer(everything(), names_to = "cod", values_to = "valor") %>%
    mutate(cod = recode(cod, rho = "Voto declarado", rho_alt = "Indecisos republicanos como Trump")) %>%
    ggplot(aes(valor, fill = cod)) +
    geom_histogram(bins = 16, alpha = 0.55, position = "identity") +
    geom_vline(xintercept = 0, linetype = "dotted") +
    scale_fill_manual(values = c("#2166ac", "#b2182b")) +
    labs(title = "Los votantes indecisos explican solo una parte del sesgo",
         x = "Correlación de defecto de datos (d.d.c.)", y = "Estados", fill = NULL) +
    theme(legend.position = "bottom"))

set.seed(2016)
guardar("elecciones_por_grupo.png",
  ggplot(g, aes(grupo, rho, colour = grupo)) +
    geom_hline(yintercept = 0, linetype = "dotted") +
    geom_jitter(width = 0.08, height = 0, alpha = 0.35) +
    geom_errorbar(data = por_grupo, aes(y = ddc_media, ymin = ddc_media - dos_ee,
                                        ymax = ddc_media + dos_ee), width = 0.12) +
    geom_point(data = por_grupo, aes(y = ddc_media), size = 4) +
    scale_colour_manual(values = colores, guide = "none") +
    labs(title = "El sesgo es mayor en los estados republicanos",
         subtitle = "Punto grande: media del grupo y ± 2 errores típicos",
         x = NULL, y = "Correlación de defecto de datos (d.d.c.)"))
