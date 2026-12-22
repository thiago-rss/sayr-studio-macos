#!/usr/bin/env bash
set -euo pipefail

# ADR-002 / ADR-003 Automated Module Boundary Audit
# Garante isolamento limpo entre Núcleo C++20, Pilar 1 (Pedagogia) e Pilar 2 (8 Plugins AUv3).
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MACOS_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "▸ [ADR-002/003 Audit] Verificando fronteiras modulares do ecossistema Sayr Audio..."

# 1. Documentação oficial ADR-002/ADR-003 e Mapa de Fronteiras
grep -q "ADR-002" "$MACOS_DIR/ARCHITECTURE_COREAUDIO.md"
test -f "$MACOS_DIR/docs/MODULE_BOUNDARIES.md"
grep -q "Sayr Dream Suite" "$MACOS_DIR/docs/MODULE_BOUNDARIES.md"

# 2. SayrDSPKernel, SayrDreamDSPKernel & SayrOudRigKernel (Camada 0) devem permanecer C++20 puro
if grep -rnE "import SwiftUI|import AppKit|StudioState|StudyDossier" "$MACOS_DIR/Sources/SayrDSPKernel/" >/dev/null 2>&1; then
  echo "FAIL [ADR-002]: SayrDSPKernel contém dependência proibida de UI/Swift!"
  exit 1
fi
test -f "$MACOS_DIR/Sources/SayrDSPKernel/SayrDreamDSPKernel.hpp"
test -f "$MACOS_DIR/Sources/SayrDSPKernel/SayrDreamDSPKernel.h"
test -f "$MACOS_DIR/Sources/SayrDSPKernel/SayrDreamDSPKernel.cpp"
test -f "$MACOS_DIR/Sources/SayrDSPKernel/SayrOudRigKernel.hpp"
test -f "$MACOS_DIR/Sources/SayrDSPKernel/SayrOudRigKernel.h"
test -f "$MACOS_DIR/Sources/SayrDSPKernel/SayrOudRigKernel.cpp"

# 3. Pilar 2 (8 Plugins AUv3) NÃO pode depender de símbolos do Pilar 1 (Pedagogia)
FORBIDDEN_IN_PLUGINS="StudyDossier|ClassroomAssignment|MicroLabWebDatabase|TakhtArrangement|SayrWorkspaceProfile|StudyCurriculumData"
for plugin_dir in SayrAUv3 SayrRetunerAUv3 SayrResonatorAUv3 SayrTapeAUv3 SayrBodyAUv3 SayrKinetixAUv3 SayrOpticAUv3 SayrOudRigAUv3; do
  if [[ ! -d "$MACOS_DIR/Sources/$plugin_dir" ]]; then
    echo "FAIL [ADR-002]: Diretório do plugin ausente: Sources/$plugin_dir"
    exit 1
  fi
  if grep -rnE "$FORBIDDEN_IN_PLUGINS" "$MACOS_DIR/Sources/$plugin_dir/" >/dev/null 2>&1; then
    echo "FAIL [ADR-002]: Plugin $plugin_dir vazou dependência da camada pedagógica!"
    grep -rnE "$FORBIDDEN_IN_PLUGINS" "$MACOS_DIR/Sources/$plugin_dir/"
    exit 1
  fi
done

# 4. Pilar 1 & Superfície Modular (ADR-003 Fase C): Desktop abre em Produção DAW por padrão
grep -q "enum SayrWorkspaceProfile" "$MACOS_DIR/Sources/SayrStudio/Models/SayrWorkspaceProfile.swift"
grep -q "workspaceProfile: SayrWorkspaceProfile = .production" "$MACOS_DIR/Sources/SayrStudio/Models/StudioState.swift"
grep -q "hasEmbeddedOudRigAUv3" "$MACOS_DIR/Sources/SayrStudio/Models/SayrPackSyncEngine.swift"
grep -q "workspaceProfile" "$MACOS_DIR/Sources/SayrStudio/Views/SanctuaryShellView.swift"
grep -q "workspaceProfile" "$MACOS_DIR/Sources/SayrStudio/Views/SayrToneAndEffectsPopoverView.swift"

echo "✓ [ADR-002/003 Audit] Fronteiras modulares (Core C++20 · Hub Desktop Produção · 8 Plugins AUv3) 100% íntegras."
