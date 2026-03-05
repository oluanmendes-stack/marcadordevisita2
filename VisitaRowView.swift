// VisitaRowView.swift
// Card visual para cada visita na lista

import SwiftUI

struct VisitaRowView: View {
    
    let visita: Visita
    @State private var showingMapAlert = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header do card
            HStack(alignment: .top, spacing: 12) {
                // Ícone de status
                ZStack {
                    Circle()
                        .fill(corIcone.opacity(0.15))
                        .frame(width: 44, height: 44)
                    
                    Image(systemName: iconeStatus)
                        .font(.system(size: 20))
                        .foregroundStyle(corIcone)
                }
                
                // Informações principais
                VStack(alignment: .leading, spacing: 4) {
                    Text(visita.endereco)
                        .font(.headline)
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                    
                    if !visita.bairro.isEmpty || !visita.cidade.isEmpty {
                        Text([visita.bairro, visita.cidade].filter { !$0.isEmpty }.joined(separator: " • "))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
                
                Spacer()
                
                // Badge "HOJE"
                if visita.isHoje {
                    Text("HOJE")
                        .font(.caption2)
                        .fontWeight(.bold)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.orange)
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            
            Divider()
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            
            // Detalhes: Data, hora e preço
            HStack(spacing: 16) {
                // Data
                Label {
                    Text(visita.dataFormatada)
                        .font(.subheadline)
                        .foregroundStyle(visita.isPassado ? .secondary : .primary)
                } icon: {
                    Image(systemName: "calendar")
                        .foregroundStyle(corIcone)
                }
                
                // Hora
                Label {
                    Text(visita.horaFormatada)
                        .font(.subheadline)
                        .foregroundStyle(visita.isPassado ? .secondary : .primary)
                } icon: {
                    Image(systemName: "clock")
                        .foregroundStyle(corIcone)
                }
                
                Spacer()
                
                // Preço
                Text(visita.precoFormatado)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundStyle(.green)
            }
            .padding(.horizontal, 16)
            
            // Anotações (se houver)
            if !visita.anotacoes.isEmpty {
                HStack(spacing: 8) {
                    Image(systemName: "note.text")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    
                    Text(visita.anotacoes)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
            }
            
            // Barra de ações
            HStack(spacing: 12) {
                // Botão Ver no Mapa
                Button {
                    abrirMaps()
                } label: {
                    Label("Ver no Mapa", systemImage: "map.fill")
                        .font(.caption)
                        .fontWeight(.medium)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(Color.blue.opacity(0.1))
                        .foregroundStyle(.blue)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }
                .buttonStyle(.plain)
                
                // Indicador de notificação
                if visita.notificacaoAgendada && !visita.isPassado {
                    HStack(spacing: 4) {
                        Image(systemName: "bell.fill")
                            .font(.caption)
                        Text("Lembrete ativo")
                            .font(.caption)
                            .fontWeight(.medium)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(Color.orange.opacity(0.1))
                    .foregroundStyle(.orange)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .background(corFundo)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(corBorda, lineWidth: visita.isHoje ? 1.5 : 0.5)
        )
        .shadow(color: .black.opacity(visita.isHoje ? 0.08 : 0.04), radius: visita.isHoje ? 8 : 4, x: 0, y: 2)
    }
    
    // MARK: - Computed visual properties
    
    private var corFundo: Color {
        if visita.isHoje {
            return Color.orange.opacity(0.06)
        } else if visita.isPassado {
            return Color(.systemBackground).opacity(0.7)
        } else {
            return Color(.systemBackground)
        }
    }
    
    private var corBorda: Color {
        if visita.isHoje {
            return Color.orange.opacity(0.4)
        } else {
            return Color(.systemGray5)
        }
    }
    
    private var corIcone: Color {
        if visita.isHoje { return .orange }
        if visita.isPassado { return .secondary }
        return .blue
    }
    
    private var iconeStatus: String {
        if visita.isPassado { return "checkmark.circle.fill" }
        if visita.isHoje { return "star.circle.fill" }
        return "house.circle.fill"
    }
    
    // MARK: - Actions
    
    private func abrirMaps() {
        guard let url = visita.mapsURL else { return }
        
        if UIApplication.shared.canOpenURL(url) {
            UIApplication.shared.open(url)
        } else {
            // Fallback para Apple Maps via URL web
            let query = visita.enderecoCompleto.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
            if let webURL = URL(string: "https://maps.apple.com/?q=\(query)") {
                UIApplication.shared.open(webURL)
            }
        }
    }
}

// MARK: - Preview

#Preview {
    let visita = Visita(
        endereco: "Rua das Flores, 123",
        bairro: "Jardim Europa",
        cidade: "São Paulo - SP",
        dataHora: Date(),
        precoImovel: 850000,
        anotacoes: "Apartamento com 3 quartos, 2 vagas de garagem. Reformado.",
        notificacaoAgendada: true
    )
    
    VisitaRowView(visita: visita)
        .padding()
        .background(Color(.systemGroupedBackground))
}
