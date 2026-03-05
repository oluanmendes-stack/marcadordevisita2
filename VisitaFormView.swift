// VisitaFormView.swift
// Formulário para criação e edição de visitas

import SwiftUI
import SwiftData

// MARK: - Mode Enum

enum FormMode {
    case nova
    case editar(Visita)
    
    var titulo: String {
        switch self {
        case .nova: return "Nova Visita"
        case .editar: return "Editar Visita"
        }
    }
    
    var botaoConfirmar: String {
        switch self {
        case .nova: return "Agendar"
        case .editar: return "Salvar"
        }
    }
}

// MARK: - VisitaFormView

struct VisitaFormView: View {
    
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    
    let mode: FormMode
    
    // MARK: - Estado do formulário
    @State private var endereco: String = ""
    @State private var bairro: String = ""
    @State private var cidade: String = ""
    @State private var dataHora: Date = Date().arredondadaParaProximaHora
    @State private var precoImovel: String = ""
    @State private var anotacoes: String = ""
    @State private var agendarNotificacao: Bool = true
    
    // MARK: - Estados de UI
    @State private var showingValidacaoAlert = false
    @State private var mensagemErro = ""
    @State private var isSaving = false
    @FocusState private var campoFocado: Campo?
    
    enum Campo: Hashable {
        case endereco, bairro, cidade, preco, anotacoes
    }
    
    // MARK: - Body
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // Seção: Localização
                    FormSectionView(titulo: "Localização", icone: "location.fill", cor: .blue) {
                        VStack(spacing: 12) {
                            FormTextField(
                                label: "Endereço *",
                                placeholder: "Ex: Rua das Flores, 123",
                                text: $endereco,
                                icon: "house",
                                keyboardType: .default
                            )
                            .focused($campoFocado, equals: .endereco)
                            .submitLabel(.next)
                            .onSubmit { campoFocado = .bairro }
                            
                            FormTextField(
                                label: "Bairro",
                                placeholder: "Ex: Jardim Europa",
                                text: $bairro,
                                icon: "mappin",
                                keyboardType: .default
                            )
                            .focused($campoFocado, equals: .bairro)
                            .submitLabel(.next)
                            .onSubmit { campoFocado = .cidade }
                            
                            FormTextField(
                                label: "Cidade / Estado",
                                placeholder: "Ex: São Paulo - SP",
                                text: $cidade,
                                icon: "building.2",
                                keyboardType: .default
                            )
                            .focused($campoFocado, equals: .cidade)
                            .submitLabel(.done)
                            .onSubmit { campoFocado = nil }
                        }
                    }
                    
                    // Seção: Data e Hora
                    FormSectionView(titulo: "Data e Hora", icone: "calendar", cor: .purple) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Quando será a visita?")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            
                            DatePicker(
                                "Data e hora",
                                selection: $dataHora,
                                in: Date()...,
                                displayedComponents: [.date, .hourAndMinute]
                            )
                            .datePickerStyle(.graphical)
                            .environment(\.locale, Locale(identifier: "pt_BR"))
                            .tint(.purple)
                        }
                    }
                    
                    // Seção: Financeiro
                    FormSectionView(titulo: "Valor do Imóvel", icone: "dollarsign.circle.fill", cor: .green) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Preço pedido *")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            
                            HStack {
                                Text("R$")
                                    .font(.headline)
                                    .foregroundStyle(.secondary)
                                    .padding(.leading, 12)
                                
                                TextField("0,00", text: $precoImovel)
                                    .keyboardType(.decimalPad)
                                    .font(.title3)
                                    .focused($campoFocado, equals: .preco)
                                    .onChange(of: precoImovel) { _, novo in
                                        precoImovel = formatarPrecoInput(novo)
                                    }
                            }
                            .frame(height: 50)
                            .background(Color(.systemGray6))
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                            
                            if let preco = precoDouble, preco > 0 {
                                Text("Valor: \(formatarMoeda(preco))")
                                    .font(.caption)
                                    .foregroundStyle(.green)
                            }
                        }
                    }
                    
                    // Seção: Anotações
                    FormSectionView(titulo: "Anotações", icone: "note.text", cor: .orange) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Observações sobre o imóvel")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            
                            TextEditor(text: $anotacoes)
                                .frame(minHeight: 100, maxHeight: 200)
                                .padding(8)
                                .background(Color(.systemGray6))
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                                .focused($campoFocado, equals: .anotacoes)
                                .overlay(alignment: .topLeading) {
                                    if anotacoes.isEmpty {
                                        Text("Ex: 3 quartos, suíte, 2 vagas...")
                                            .foregroundStyle(.tertiary)
                                            .padding(.top, 16)
                                            .padding(.leading, 12)
                                            .allowsHitTesting(false)
                                    }
                                }
                        }
                    }
                    
                    // Seção: Notificação
                    FormSectionView(titulo: "Lembrete", icone: "bell.fill", cor: .red) {
                        Toggle(isOn: $agendarNotificacao) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Notificar 1 hora antes")
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                
                                Text("Enviar alerta com o endereço da visita")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .tint(.red)
                        
                        if !NotificationManager.shared.isAuthorized && agendarNotificacao {
                            HStack(spacing: 8) {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundStyle(.orange)
                                
                                Text("Permissão de notificações necessária.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                
                                Spacer()
                                
                                Button("Ativar") {
                                    NotificationManager.shared.abrirConfiguracoes()
                                }
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundStyle(.orange)
                            }
                            .padding(10)
                            .background(Color.orange.opacity(0.1))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                        }
                    }
                    
                    // Espaço extra no fim
                    Spacer().frame(height: 20)
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(mode.titulo)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancelar") {
                        dismiss()
                    }
                    .foregroundStyle(.secondary)
                }
                
                ToolbarItem(placement: .topBarTrailing) {
                    Button(mode.botaoConfirmar) {
                        salvar()
                    }
                    .fontWeight(.semibold)
                    .disabled(isSaving)
                }
                
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Pronto") {
                        campoFocado = nil
                    }
                }
            }
            .alert("Campos obrigatórios", isPresented: $showingValidacaoAlert) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(mensagemErro)
            }
            .onAppear {
                carregarDadosParaEditar()
            }
            .task {
                await NotificationManager.shared.checkAuthorizationStatus()
            }
        }
    }
    
    // MARK: - Helpers
    
    private var precoDouble: Double? {
        let limpo = precoImovel.replacingOccurrences(of: ".", with: "").replacingOccurrences(of: ",", with: ".")
        return Double(limpo)
    }
    
    private func formatarPrecoInput(_ texto: String) -> String {
        let numerosApenas = texto.filter { $0.isNumber }
        guard !numerosApenas.isEmpty else { return "" }
        let numero = (Double(numerosApenas) ?? 0) / 100
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.locale = Locale(identifier: "pt_BR")
        formatter.minimumFractionDigits = 2
        formatter.maximumFractionDigits = 2
        return formatter.string(from: NSNumber(value: numero)) ?? texto
    }
    
    private func formatarMoeda(_ valor: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.locale = Locale(identifier: "pt_BR")
        return formatter.string(from: NSNumber(value: valor)) ?? "R$ 0,00"
    }
    
    private func carregarDadosParaEditar() {
        if case .editar(let visita) = mode {
            endereco = visita.endereco
            bairro = visita.bairro
            cidade = visita.cidade
            dataHora = visita.dataHora
            anotacoes = visita.anotacoes
            agendarNotificacao = visita.notificacaoAgendada
            // Formatar preço para exibição
            precoImovel = formatarPrecoInput(String(Int(visita.precoImovel * 100)))
        }
    }
    
    // MARK: - Validação e Salvamento
    
    private func validar() -> Bool {
        if endereco.trimmingCharacters(in: .whitespaces).isEmpty {
            mensagemErro = "O endereço é obrigatório."
            return false
        }
        guard let preco = precoDouble, preco > 0 else {
            mensagemErro = "Informe um preço válido para o imóvel."
            return false
        }
        if dataHora < Date() {
            mensagemErro = "A data da visita não pode ser no passado."
            return false
        }
        return true
    }
    
    private func salvar() {
        campoFocado = nil
        
        guard validar() else {
            showingValidacaoAlert = true
            return
        }
        
        isSaving = true
        let preco = precoDouble ?? 0
        
        switch mode {
        case .nova:
            let novaVisita = Visita(
                endereco: endereco.trimmingCharacters(in: .whitespaces),
                bairro: bairro.trimmingCharacters(in: .whitespaces),
                cidade: cidade.trimmingCharacters(in: .whitespaces),
                dataHora: dataHora,
                precoImovel: preco,
                anotacoes: anotacoes.trimmingCharacters(in: .whitespaces),
                notificacaoAgendada: agendarNotificacao
            )
            modelContext.insert(novaVisita)
            
            if agendarNotificacao {
                let agendado = NotificationManager.shared.agendarNotificacao(para: novaVisita)
                novaVisita.notificacaoAgendada = agendado
            }
            
        case .editar(let visita):
            // Cancelar notificação antiga
            NotificationManager.shared.cancelarNotificacao(para: visita.id)
            
            // Atualizar propriedades
            visita.endereco = endereco.trimmingCharacters(in: .whitespaces)
            visita.bairro = bairro.trimmingCharacters(in: .whitespaces)
            visita.cidade = cidade.trimmingCharacters(in: .whitespaces)
            visita.dataHora = dataHora
            visita.precoImovel = preco
            visita.anotacoes = anotacoes.trimmingCharacters(in: .whitespaces)
            
            // Reagendar notificação se necessário
            if agendarNotificacao {
                let agendado = NotificationManager.shared.agendarNotificacao(para: visita)
                visita.notificacaoAgendada = agendado
            } else {
                visita.notificacaoAgendada = false
            }
        }
        
        dismiss()
    }
}

// MARK: - FormSectionView

struct FormSectionView<Content: View>: View {
    let titulo: String
    let icone: String
    let cor: Color
    @ViewBuilder let content: Content
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: icone)
                    .font(.subheadline)
                    .foregroundStyle(cor)
                
                Text(titulo)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundStyle(cor)
            }
            
            content
        }
        .padding(16)
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.04), radius: 4, x: 0, y: 2)
    }
}

// MARK: - FormTextField

struct FormTextField: View {
    let label: String
    let placeholder: String
    @Binding var text: String
    let icon: String
    let keyboardType: UIKeyboardType
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
            
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(width: 20)
                
                TextField(placeholder, text: $text)
                    .keyboardType(keyboardType)
                    .autocorrectionDisabled()
            }
            .padding(.horizontal, 12)
            .frame(height: 46)
            .background(Color(.systemGray6))
            .clipShape(RoundedRectangle(cornerRadius: 10))
        }
    }
}

// MARK: - Date Extension

extension Date {
    /// Arredonda para a próxima hora cheia
    var arredondadaParaProximaHora: Date {
        var componentes = Calendar.current.dateComponents([.year, .month, .day, .hour], from: self)
        componentes.hour = (componentes.hour ?? 0) + 1
        componentes.minute = 0
        componentes.second = 0
        return Calendar.current.date(from: componentes) ?? self
    }
}
