import SwiftUI
import SwitchboardCore

struct RulesView: View {
    let switchboard: Switchboard

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionTitle("Rules")
            ForEach(switchboard.config.rules) { rule in
                RuleRow(rule: rule, switchboard: switchboard)
            }
            AddRuleRow(switchboard: switchboard)
        }
    }
}

struct RuleRow: View {
    let rule: Rule
    let switchboard: Switchboard

    var body: some View {
        HStack(spacing: 8) {
            Text(rule.domain)
                .lineLimit(1)
                .truncationMode(.middle)
            Spacer()
            ProfilePicker(
                selection: Binding(
                    get: { rule.profile },
                    set: { switchboard.set(Rule(domain: rule.domain, profile: $0)) }),
                profiles: switchboard.profiles)
            Button {
                switchboard.remove(rule)
            } label: {
                Image(systemName: "minus.circle.fill")
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
            .help("Remove this rule")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .glassEffect(.regular, in: .rect(cornerRadius: 12))
    }
}

struct AddRuleRow: View {
    let switchboard: Switchboard
    @State private var typed = ""
    @State private var profile = ""

    private var domain: String? { Rule.domain(from: typed) }

    var body: some View {
        HStack(spacing: 8) {
            TextField("Add a domain", text: $typed)
                .textFieldStyle(.plain)
                .onSubmit(add)
            ProfilePicker(selection: $profile, profiles: switchboard.profiles)
            Button(action: add) {
                Image(systemName: "plus")
            }
            .buttonStyle(.glass)
            .disabled(domain == nil || profile.isEmpty)
        }
        .padding(.leading, 12)
        .padding(.trailing, 6)
        .padding(.vertical, 6)
        .glassEffect(.regular, in: .rect(cornerRadius: 12))
        .onAppear(perform: pickFirstProfile)
        .onChange(of: switchboard.profiles) { pickFirstProfile() }
    }

    private func add() {
        guard let domain, !profile.isEmpty else { return }
        switchboard.set(Rule(domain: domain, profile: profile))
        typed = ""
    }

    private func pickFirstProfile() {
        if profile.isEmpty, let first = switchboard.profiles.first {
            profile = first.directory
        }
    }
}

/// Chrome's profiles by the names Chrome shows; the rule stores the folder.
struct ProfilePicker: View {
    @Binding var selection: String
    let profiles: [ChromeProfile]

    var body: some View {
        Picker("Profile", selection: $selection) {
            ForEach(profiles) { profile in
                Text(profile.name).tag(profile.directory)
            }
            if !profiles.contains(where: { $0.directory == selection }) {
                Text(selection.isEmpty ? "Choose a profile" : selection).tag(selection)
            }
        }
        .labelsHidden()
        .pickerStyle(.menu)
        .fixedSize()
    }
}
