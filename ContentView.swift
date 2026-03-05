// ContentView.swift
// Tela principal com lista cronológica de visitas

import SwiftUI
import SwiftData

struct ContentView: View {
    
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Visita.dataHora, order: .forward) private var visitas: [Visita]
    
    @State private var showingNovaVisita = false
    @State private var visitaParaEditar: Visita? = nil
    @State private var searchText = ""
    @State private var filtro: FiltroVisitas = .todas
    
    private var visitasFiltradas: [Visita] {
        var resultado = visitas
        
        // Filtro por texto
        if !searchText.isEmpty {
            resultado = resultado.filter {
                $0.enderecoCompleto.localizedCaseInsensitiveContains(searchText) ||
                $0.anotacoes.localizedCaseInsensitiveContains(searchText)
            }
        }
        
        // Filtro por período
        switch filtro {
        case .todas:
            break
        case .hoje:
            resultado = resultado.filter { $0.isHoje }
        case .proximas:
            resultado = resultado.filter { !$0.isPassado }
        case .passadas:
            resultado = resultado.filter { $0.isPassado }
        }
        
        return resultado
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Filtros
                FiltroView(filtroSelecionado: $filtro, totalHoje: totalHoje)
                    .padding(.vertical, 8)
                
                // Lista ou estado vazio
                if visitasFiltradas.isEmpty {
                    EmptyStateView(filtro: filtro, showingNovaVisita: $showingNovaVisita)
                } else {
                    List {
                        ForEach(visitasFiltradas) { visita in
                            VisitaRowView(visita: visita)
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    visitaParaEditar = visita
                                }
                                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                    Button(role: .destructive) {
                                        deletarVisita(visita)
                                    } label: {
                                        Label("Excluir", systemImage: "trash")
                                    }
                                }
                                .swipeActions(edge: .leading) {
                                    Button {
                                        visitaParaEditar = visita
                                    } label: {
                                        Label("Editar", systemImage: "pencil")
                                    }
                                    .tint(.blue)
                                }
                                .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                                .listRowSeparator(.hidden)
                                .listRowBackground(Color.clear)
                        }
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Visitas a Imóveis")
            .navigationBarTitleDisplayMode(.large)
            .searchable(text: $searchText, prompt: "Buscar por endereço...")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingNovaVisita = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title2)
                            .foregroundStyle(.blue)
                    }
                }
                
                ToolbarItem(placement: .topBarLeading) {
                    if !visitas.isEmpty {
                        Text("\(visitas.count) visita\(visitas.count == 1 ? "" : "s")")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .sheet(isPresented: $showingNovaVisita) {
                VisitaFormView(mode: .nova)
            }
            .sheet(item: $visitaParaEditar) { visita in
                VisitaFormView(mode: .editar(visita))
            }
        }
    }
    
    // MARK: - Helpers
    
    private var totalHoje: Int {
        visitas.filter { $0.isHoje }.count
    }
    
    private func deletarVisita(_ visita: Visita) {
        NotificationManager.shared.cancelarNotificacao(para: visita.id)
        modelContext.delete(visita)
    }
}

// MARK: - Filtro Enum

enum FiltroVisitas: String, CaseIterable {
    case todas = "Todas"
    case hoje = "Hoje"
    case proximas = "Próximas"
    case passadas = "Passadas"
}

// MARK: - FiltroView

struct FiltroView: View {
    @Binding var filtroSelecionado: FiltroVisitas
    let totalHoje: Int
    
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(FiltroVisitas.allCases, id: \.self) { filtro in
                    Button {
                        withAnimation(.spring(response: 0.3)) {
                            filtroSelecionado = filtro
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Text(filtro.rawValue)
                                .font(.subheadline)
                                .fontWeight(filtroSelecionado == filtro ? .semibold : .regular)
                            
                            if filtro == .hoje && totalHoje > 0 {
                                Text("\(totalHoje)")
                                    .font(.caption2)
                                    .fontWeight(.bold)
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 2)
                                    .background(filtroSelecionado == .hoje ? Color.white.opacity(0.3) : Color.orange)
                                    .foregroundStyle(filtroSelecionado == .hoje ? Color.white : Color.white)
                                    .clipShape(Capsule())
                            }
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(filtroSelecionado == filtro ? Color.blue : Color(.systemBackground))
                        .foregroundStyle(filtroSelecionado == filtro ? .white : .primary)
                        .clipShape(Capsule())
                        .shadow(color: .black.opacity(0.08), radius: 3, x: 0, y: 1)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
        }
    }
}

// MARK: - EmptyStateView

struct EmptyStateView: View {
    let filtro: FiltroVisitas
    @Binding var showingNovaVisita: Bool
    
    var body: some View {
        VStack(spacing: 20) {
            Spacer()
            
            Image(systemName: iconePorFiltro)
                .font(.system(size: 64))
                .foregroundStyle(.tertiary)
            
            VStack(spacing: 8) {
                Text(tituloPorFiltro)
                    .font(.title3)
                    .fontWeight(.semibold)
                
                Text(subtituloPorFiltro)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            
            if filtro == .todas {
                Button {
                    showingNovaVisita = true
                } label: {
                    Label("Agendar Visita", systemImage: "plus")
                        .padding(.horizontal, 24)
                        .padding(.vertical, 12)
                        .background(Color.blue)
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                }
            }
            
            Spacer()
        }
        .padding(.horizontal, 40)
    }
    
    private var iconePorFiltro: String {
        switch filtro {
        case .todas: return "house.circle"
        case .hoje: return "calendar.circle"
        case .proximas: return "clock.circle"
        case .passadas: return "checkmark.circle"
        }
    }
    
    private var tituloPorFiltro: String {
        switch filtro {
        case .todas: return "Nenhuma visita ainda"
        case .hoje: return "Nada para hoje"
        case .proximas: return "Sem visitas futuras"
        case .passadas: return "Sem visitas passadas"
        }
    }
    
    private var subtituloPorFiltro: String {
        switch filtro {
        case .todas: return "Agende sua primeira visita a um imóvel"
        case .hoje: return "Você não tem visitas agendadas para hoje"
        case .proximas: return "Agende novas visitas para aparecerem aqui"
        case .passadas: return "Suas visitas anteriores aparecerão aqui"
        }
    }
}
