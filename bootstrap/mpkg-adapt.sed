# Replace the source package and collect only the byte helpers this module uses.
1 {
    :more
    $! {
        N
        b more
    }
    s/^[^\n]*/package mois.compiler.project/
    s/\nimport mpkg\.[^\n]*//g
    /textBytes(/s/^[^\n]*/&\nimport mois.compiler.runtime.textBytes/
    /bytesText(/s/^[^\n]*/&\nimport mois.compiler.runtime.bytesText/
    s/^[^\n]*/&\nimport mois.compiler.runtime/
}
