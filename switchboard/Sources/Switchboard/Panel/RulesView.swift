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
                    get: { ChromeProfile(directory: rule.folder, name: rule.profile) },
                    set: { profile in
                        if let profile {
                            switchboard.set(Rule(domain: rule.domain, chromeProfile: profile))
                        }
                    }),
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
    @State private var profile: ChromeProfile?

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
            .disabled(domain == nil || profile == nil)
        }
        .padding(.leading, 12)
        .padding(.trailing, 6)
        .padding(.vertical, 6)
        .glassEffect(.regular, in: .rect(cornerRadius: 12))
        .onAppear(perform: pickFirstProfile)
        .onChange(of: switchboard.profiles) { pickFirstProfile() }
    }

    private func add() {
        guard let domain, let profile else { return }
        switchboard.set(Rule(domain: domain, chromeProfile: profile))
        typed = ""
    }

    private func pickFirstProfile() {
        if profile == nil {
            profile = switchboard.profiles.first
        }
    }
}

/// Chrome's profiles by the names Chrome shows. The chosen profile stays listed even when Chrome's
/// profile list can't be read.
struct ProfilePicker: View {
    @Binding var selection: ChromeProfile?
    let profiles: [ChromeProfile]

    var body: some View {
        Picker("Profile", selection: $selection) {
            ForEach(choices) { profile in
                Text(profile.name).tag(Optional(profile))
            }
            if selection == nil {
                Text("Choose a profile").tag(ChromeProfile?.none)
            }
        }
        .labelsHidden()
        .pickerStyle(.menu)
        .fixedSize()
    }

    private var choices: [ChromeProfile] {
        guard let selection, !profiles.contains(selection) else { return profiles }
        return profiles + [selection]
    }
}
