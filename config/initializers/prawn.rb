# Prawn warns whenever text outside ASCII is drawn with its built-in fonts. The
# proposal PDFs are Latin-1 (Brazilian Portuguese) and those fonts render them
# correctly, so the generic warning is noise.
Prawn::Fonts::AFM.hide_m17n_warning = true
