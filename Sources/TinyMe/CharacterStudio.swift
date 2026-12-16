import SwiftUI
import RoutineCore

struct CharacterStudio: View {
    @AppStorage("defaultPet") private var defaultPet = "cat"
    @ObservedObject var library: CharacterLibrary
    @ObservedObject var model: CompanionModel
    @StateObject private var generator = StudioGenerator()
    @StateObject private var packPreview = CharacterLibrary(loadSaved: false)
    @State private var recipe = StudioRecipe()
    @State private var pose = "idle"
    @State private var step = 0
    @State private var replay = UUID()
    @State private var confirmRemove = false
    @State private var showSetup = false
    @State private var showAdvanced = false
    @State private var showImport = false
    @State private var creationPreview = false
    @State private var applied = false
    @State private var keyInput = ""
    @State private var confirmRemoveKey = false
    @State private var useDesktopReference = false
    @State private var showCloudConfirmation = false
    @State private var cloudAnimations = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let ink = Color(red: 0.28, green: 0.24, blue: 0.33)
    private let accent = Color(red: 0.43, green: 0.34, blue: 0.64)
    private var canCreate: Bool { generator.canGenerate && !generator.busy && !generator.checkingAccess && (recipe.subject != .person || library.reference != nil || (useDesktopReference && library.hasArtwork)) }

    var body: some View {
        VStack(spacing: 0) {
            header
            steps
            HStack(alignment: .top, spacing: 0) {
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 22) {
                            if step == 0 {
                                subjectCard
                                importCard
                            } else if step == 1 {
                                styles
                                personalTouches
                            } else {
                                heading("3", "Meet your companion", "Create a portrait, check the little details, then add matching animations.")
                                generationCard.id("provider")
                                if generator.provider == .local { engineCard.id("engine") }
                            }
                        }.padding(26)
                    }.id(step).onChange(of: showSetup) { expanded in
                        if expanded {
                            DispatchQueue.main.async {
                                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.25)) {
                                    proxy.scrollTo(generator.provider == .openAI ? "provider" : "engine", anchor: generator.provider == .openAI ? .top : .bottom)
                                }
                            }
                        }
                    }
                }.frame(maxWidth: .infinity)
                Rectangle().fill(ink.opacity(0.08)).frame(width: 1)
                ScrollView { preview.padding(24) }.frame(width: 340)
                    .background(Color(red: 0.96, green: 0.94, blue: 0.98))
            }
            footer
        }
        .frame(minWidth: 1010, idealWidth: 1100, minHeight: 700, idealHeight: 790)
        .foregroundStyle(ink).tint(accent).background(Color(red: 0.99, green: 0.98, blue: 0.96))
        .environment(\.colorScheme, .light)
        .onAppear {
            generator.refresh()
            if library.reference == nil && !library.hasArtwork { recipe.subject = defaultPet == "dog" ? .dog : .cat }
            useDesktopReference = library.hasArtwork
            if let pack = generator.packURL { do { try packPreview.previewPack(pack) } catch { generator.error = error.localizedDescription } }
        }
        .onDisappear { keyInput = "" }
        .onChange(of: step) { index in
            if index < 2 { creationPreview = false }
        }
        .onChange(of: generator.draftURL) { _ in creationPreview = true; applied = false; pose = "idle" }
        .onChange(of: generator.packURL) { url in
            guard let url else { return }
            do { try packPreview.previewPack(url); creationPreview = true; applied = false; pose = "idle" }
            catch { generator.error = error.localizedDescription }
        }
        .alert("A little help needed", isPresented: Binding(get: { library.error != nil || generator.error != nil }, set: { if !$0 { library.error = nil; generator.error = nil } })) {
            Button("Open local engine log") { generator.showLog() }
            Button("OK", role: .cancel) { library.error = nil; generator.error = nil }
        } message: { Text(library.error ?? generator.error ?? "") }
        .confirmationDialog("Remove your saved reference photo?", isPresented: $confirmRemove) {
            Button("Remove photo", role: .destructive) { library.removeReference() }
        }
        .confirmationDialog("Create with OpenAI?", isPresented: $showCloudConfirmation, titleVisibility: .visible) {
            Button(cloudAnimations ? "Generate \(CharacterAction.allCases.count) sheets (paid)" : "Generate 1 image (paid)") {
                if cloudAnimations { generator.animate() } else { startPortrait() }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(cloudAnimations
                 ? "TinyMe will send the approved draft character and its saved style instructions to OpenAI (\(generator.openAIModel.rawValue)) in up to \(CharacterAction.allCases.count) sequential paid image requests. No automatic retries. Stopping prevents later requests, but an image already being processed may still be billed."
                 : "TinyMe will send \(recipe.subject == .person ? (useDesktopReference && library.hasArtwork ? "your current desktop character" : "your selected reference photo") : "your character description") and the selected style instructions to OpenAI (\(generator.openAIModel.rawValue)) for one paid image. API billing is separate from ChatGPT. Stopping may not prevent billing for a request already sent.")
        }
    }

    private var header: some View {
        HStack(spacing: 16) {
            Image(nsImage: GardenArt.icon).resizable().scaledToFit().frame(width: 52, height: 52)
            VStack(alignment: .leading, spacing: 4) {
                Text("Character Studio").font(.system(size: 25, weight: .bold, design: .rounded))
                Text("Start with a photo or a pet, then choose a look you love.").font(.system(size: 12)).foregroundStyle(.secondary)
            }
            Spacer()
            Label(generator.provider == .openAI ? "OpenAI · your API key" : "Made on your Mac", systemImage: generator.provider == .openAI ? "cloud" : "lock.shield")
                .font(.system(size: 11, weight: .medium)).foregroundStyle(accent)
                .padding(.horizontal, 13).padding(.vertical, 9).background(.white.opacity(0.8), in: Capsule())
        }.padding(.horizontal, 28).padding(.vertical, 20).background(.white.opacity(0.5))
            .overlay(alignment: .bottom) { Divider().opacity(0.5) }
    }

    private var steps: some View {
        HStack(spacing: 12) {
            ForEach(Array(["Choose your subject", "Pick a look", "Meet your companion"].enumerated()), id: \.offset) { index, title in
                Button { step = index } label: {
                    HStack(spacing: 9) {
                        Text(index < step ? "✓" : "\(index + 1)")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .frame(width: 26, height: 26)
                            .background(step == index ? accent : accent.opacity(0.08), in: Circle())
                            .foregroundStyle(step == index ? .white : accent)
                        Text(title).font(.system(size: 12, weight: step == index ? .bold : .medium, design: .rounded))
                        Spacer(minLength: 0)
                    }.padding(11).background(step == index ? .white : .clear, in: RoundedRectangle(cornerRadius: 14))
                }.buttonStyle(.plain).disabled(generator.busy)
                    .accessibilityAddTraits(step == index ? .isSelected : [])
            }
        }.padding(.horizontal, 26).padding(.vertical, 12)
    }

    private func heading(_ number: String, _ title: String, _ subtitle: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text(number).font(.system(size: 11, weight: .bold, design: .rounded)).foregroundStyle(accent)
                .frame(width: 25, height: 25).background(accent.opacity(0.10), in: Circle())
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.system(size: 16, weight: .bold, design: .rounded))
                Text(subtitle).font(.system(size: 11)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var generationCard: some View {
        VStack(alignment: .leading, spacing: 13) {
            Text("Choose your creation engine").font(.system(size: 15, weight: .bold, design: .rounded))
            Picker("Creation engine", selection: $generator.provider) {
                ForEach(GenerationProvider.allCases) { Text($0.title).tag($0) }
            }.pickerStyle(.segmented).labelsHidden()
            if generator.provider == .openAI {
                Picker("Image model", selection: $generator.openAIModel) {
                    ForEach(OpenAIImageModel.allCases) { Text($0.title).tag($0) }
                }.font(.system(size: 12))
                Text(generator.openAIModel.rawValue).font(.system(size: 10, design: .monospaced)).foregroundStyle(.secondary)
                Text("Use your own OpenAI API account. Creating a portrait sends the selected photo or character reference to OpenAI. Cats and dogs send a description. Paid API usage is separate from ChatGPT.")
                    .font(.system(size: 11)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 9) {
                    SecureField(generator.hasAPIKey ? "Paste a replacement API key…" : "Paste your OpenAI API key…", text: $keyInput)
                        .textFieldStyle(.roundedBorder).privacySensitive().accessibilityLabel("OpenAI API key")
                    Button("Save in Keychain") {
                        if generator.saveAPIKey(keyInput) { keyInput = "" }
                    }.disabled(keyInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }.font(.system(size: 11))
                HStack(spacing: 13) {
                    Label(generator.hasAPIKey ? "Key saved on this Mac" : "No key saved", systemImage: "key.fill")
                        .font(.system(size: 10, weight: .medium)).foregroundStyle(.secondary)
                    if generator.hasAPIKey {
                        Button(generator.checkingAccess ? "Checking…" : "Check model access") { generator.checkAccess() }.disabled(generator.checkingAccess)
                        Button("Remove key") { confirmRemoveKey = true }.foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 0)
                    Link("Get an API key", destination: URL(string: "https://platform.openai.com/api-keys")!)
                }.font(.system(size: 10)).buttonStyle(.borderless)
                Text(generator.accessStatus).font(.system(size: 10)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                Text("The access check doesn't create an image. Your key isn't saved in settings, logs or GitHub. The exact model used by this chat isn't exposed; matching results still needs review.")
                    .font(.system(size: 10)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            } else {
                Text(generator.ready ? "Local engine installed. Photos stay on this Mac; there is no per-image API fee. Likeness and animation consistency are experimental." : "Use an Apple Silicon Mac with the local engine below. No API key or cloud image fee is needed; a large model download is required.")
                    .font(.system(size: 11)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
        }.padding(16).studioCard().disabled(generator.busy || generator.checkingAccess)
            .confirmationDialog("Remove your OpenAI API key from this Mac?", isPresented: $confirmRemoveKey, titleVisibility: .visible) {
                Button("Remove saved key", role: .destructive) { generator.removeAPIKey(); keyInput = "" }
                Button("Cancel", role: .cancel) {}
            }
    }

    private var subjectCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            heading("1", "Choose your subject", "Start with yourself, or make a tiny four-legged friend.")
            HStack(spacing: 8) {
                ForEach(StudioSubject.allCases) { subject in
                    Button { recipe.subject = subject; creationPreview = false; pose = "idle" } label: {
                        Label(subject.rawValue, systemImage: subject.symbol)
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                            .frame(maxWidth: .infinity).padding(.vertical, 10)
                            .background(recipe.subject == subject ? accent.opacity(0.11) : .white, in: RoundedRectangle(cornerRadius: 12))
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(recipe.subject == subject ? accent.opacity(0.6) : ink.opacity(0.10)))
                    }.buttonStyle(.plain).accessibilityAddTraits(recipe.subject == subject ? .isSelected : [])
                }
            }.disabled(generator.busy)
            if recipe.subject == .person {
                HStack(spacing: 15) {
                    Button { chooseStudioReference() } label: {
                        ZStack {
                            RoundedRectangle(cornerRadius: 13).fill(accent.opacity(0.06))
                            if useDesktopReference && library.hasArtwork, let photo = library.image(for: "idle", time: 0, still: true) {
                                Image(nsImage: photo).resizable().scaledToFit().frame(width: 76, height: 84)
                            } else if let photo = library.reference {
                                Image(nsImage: photo).resizable().scaledToFill().frame(width: 76, height: 84).clipped()
                            } else {
                                Image(systemName: "person.crop.rectangle.badge.plus").font(.system(size: 26, weight: .light)).foregroundStyle(accent)
                            }
                        }.frame(width: 76, height: 84).clipShape(RoundedRectangle(cornerRadius: 13))
                    }.buttonStyle(.plain).accessibilityLabel("Choose reference photo")
                    VStack(alignment: .leading, spacing: 7) {
                        Text(useDesktopReference && library.hasArtwork ? "Using your desktop character" : library.reference == nil ? "Choose a favorite photo" : "Your reference photo")
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                        Text("A clear face, good light, and your favorite outfit.\nJPG, PNG or HEIC · up to 20 MB").font(.system(size: 11)).foregroundStyle(.secondary)
                        HStack(spacing: 15) {
                            Button(library.reference == nil ? "Upload my photo…" : "Change photo…") { chooseStudioReference() }
                            if library.reference != nil { Button("Remove") { confirmRemove = true }.foregroundStyle(.secondary) }
                        }.font(.system(size: 11, weight: .semibold)).buttonStyle(.borderless)
                    }
                    Spacer(minLength: 0)
                }.padding(14).studioCard().disabled(generator.busy)
            } else {
                HStack(spacing: 12) {
                    Image(systemName: "pawprint.fill").font(.system(size: 24)).foregroundStyle(accent)
                    VStack(alignment: .leading, spacing: 5) {
                        Text(recipe.subject == .cat ? "A tiny purr-sonality." : "Your new little best friend.")
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                        Text("No photo needed. Choose a style and describe fur colors or markings in the next step.")
                            .font(.system(size: 11)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    }
                }.frame(maxWidth: .infinity, minHeight: 72, alignment: .leading).padding(14).studioCard()
            }
            if recipe.subject == .person && library.hasArtwork {
                Picker("Likeness reference", selection: $useDesktopReference) {
                    Text("My uploaded photo").tag(false)
                    Text("My current desktop character").tag(true)
                }.font(.system(size: 11)).disabled(generator.busy)
                Text(useDesktopReference ? "Uses the approved character currently on your desktop to preserve the face and design you already like." : "Uses your saved photo as the likeness reference.")
                    .font(.system(size: 10)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var styles: some View {
        VStack(alignment: .leading, spacing: 14) {
            heading("2", "Pick a look", "One character, five lovely possibilities. Samples show the art style.")
            HStack(alignment: .top, spacing: 8) {
                ForEach(CharacterStyle.allCases) { style in
                    Button { recipe.style = style; creationPreview = false } label: {
                        VStack(spacing: 9) {
                            ZStack(alignment: .topTrailing) {
                                RoundedRectangle(cornerRadius: 14).fill(style.color.opacity(0.42))
                                if let image = studioSample(style) {
                                    Image(nsImage: image).resizable().interpolation(style == .pixels ? .none : .high).scaledToFit().padding(5)
                                } else {
                                    Image(systemName: "pawprint.fill").font(.system(size: 30)).frame(maxWidth: .infinity, maxHeight: .infinity).foregroundStyle(accent.opacity(0.5))
                                }
                                if recipe.style == style { Image(systemName: "checkmark.circle.fill").font(.system(size: 15)).foregroundStyle(accent, .white).padding(5) }
                            }.frame(height: 98)
                            Text(style.title).font(.system(size: 10, weight: .bold, design: .rounded)).lineLimit(1).minimumScaleFactor(0.8)
                            Text(style.shortLabel).font(.system(size: 9)).foregroundStyle(.secondary)
                        }.padding(6).padding(.bottom, 5).frame(maxWidth: .infinity)
                            .background(.white, in: RoundedRectangle(cornerRadius: 18))
                            .overlay(RoundedRectangle(cornerRadius: 18).stroke(recipe.style == style ? accent : ink.opacity(0.08), lineWidth: recipe.style == style ? 2 : 1))
                    }.buttonStyle(.plain).accessibilityLabel("\(style.title), \(style.shortLabel)").accessibilityAddTraits(recipe.style == style ? .isSelected : [])
                }
            }.disabled(generator.busy)
        }
    }

    private var personalTouches: some View {
        VStack(alignment: .leading, spacing: 14) {
            heading("♡", "A few personal touches", "Small touches make a big personality.")
            VStack(alignment: .leading, spacing: 13) {
                if recipe.subject == .person {
                    Picker("Outfit", selection: $recipe.outfit) { ForEach(StudioOutfit.allCases) { Text($0.rawValue).tag($0) } }.font(.system(size: 12))
                }
                Toggle("Extra cute proportions", isOn: $recipe.extraCute).font(.system(size: 12)).toggleStyle(.switch).controlSize(.small)
                TextField(recipe.subject == .person ? "Little details… glasses, curls, favorite colors" : "Little details… fur colors, markings, a favorite bandana", text: $recipe.details)
                    .textFieldStyle(.roundedBorder).font(.system(size: 12))
                    .onChange(of: recipe.details) { value in if value.count > 600 { recipe.details = String(value.prefix(600)) } }
                DisclosureGroup("Quality & variations", isExpanded: $showAdvanced) {
                    VStack(alignment: .leading, spacing: 10) {
                        Picker("Detail", selection: $recipe.detailed) {
                            Text(generator.provider == .openAI ? "Medium quality · 1024 px" : "Quick look · 768 px").tag(false)
                            Text(generator.provider == .openAI ? "High quality · 1024 px" : "Finishing touch · 1024 px").tag(true)
                        }
                        if generator.provider == .local { HStack {
                            Text("Variation").font(.system(size: 11))
                            TextField("Seed", value: $recipe.seed, formatter: NumberFormatter()).frame(width: 85).textFieldStyle(.roundedBorder)
                            Button("Surprise me") { recipe.seed = Int.random(in: 1...999999) }.buttonStyle(.borderless)
                        } } else {
                            Text("OpenAI variations do not use a fixed seed. Each new creation is a separate paid request.").font(.system(size: 10)).foregroundStyle(.secondary)
                        }
                        Text("Check likeness before creating animations. A new variation changes the result while keeping your style.").font(.system(size: 10)).foregroundStyle(.secondary)
                    }.padding(.top, 10)
                }.font(.system(size: 11))
            }.padding(16).studioCard().disabled(generator.busy)
        }
    }

    private var engineCard: some View {
        DisclosureGroup(isExpanded: $showSetup) {
            VStack(alignment: .leading, spacing: 12) {
                Text(generator.supported ? "Setup installs an isolated engine. Your first creation downloads model files, which may require around 15 GB plus temporary storage. Keep at least 25 GB free. Photos stay on this Mac." : "Local creation requires Apple Silicon and macOS 14 or newer. You can still import artwork.")
                    .font(.system(size: 11)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                Text("Experimental local generation: check likeness, edges and animation alignment. Exact resemblance is not guaranteed.").font(.system(size: 11)).foregroundStyle(.secondary)
                HStack {
                    if !generator.ready { Button("Set up local creation") { generator.setup() }.buttonStyle(.borderedProminent).disabled(generator.busy || !generator.supported) }
                    Button("Open engine log") { generator.showLog() }.buttonStyle(.borderless)
                    Button("Show saved creations") { generator.revealCreations() }.buttonStyle(.borderless)
                }.font(.system(size: 11))
            }.padding(.top, 12)
        } label: {
            HStack {
                Label(generator.ready ? "On-device engine · ready" : "Set up on-device creation", systemImage: generator.ready ? "checkmark.shield" : "cpu").font(.system(size: 12, weight: .semibold))
                Spacer()
                Text("No per-image API fee").font(.system(size: 10)).foregroundStyle(.secondary)
            }
        }.padding(16).studioCard()
    }

    private var importCard: some View {
        DisclosureGroup("Already have artwork?", isExpanded: $showImport) {
            HStack {
                Button("Import PNG…") { library.chooseArtwork(); creationPreview = false }
                Button("Import animation pack…") { library.choosePack(); creationPreview = false }
                Button("Export brief…") { library.exportCreationBrief() }
            }.buttonStyle(.borderless).font(.system(size: 11)).padding(.top, 10).disabled(generator.busy)
        }.font(.system(size: 11)).foregroundStyle(.secondary)
    }

    private var showingSample: Bool {
        !creationPreview && (step == 1 || (step == 2 && recipe.style != .pixels))
    }
    private var previewCaption: String {
        if creationPreview { return generator.recipe?.style.title ?? recipe.style.title }
        if showingSample { return recipe.style.title + " · style sample" }
        if recipe.subject == .person { return library.hasArtwork ? "Your desktop companion" : "Your current pet" }
        return recipe.subject == .cat ? "Apricot · built-in cat" : "Pippin · built-in dog"
    }
    private var still: Bool { reduceMotion || model.reduceMotion }
    private var preview: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack {
                Text("YOUR LITTLE WORLD").font(.system(size: 10, weight: .bold, design: .rounded)).tracking(1.3).foregroundStyle(accent.opacity(0.7))
                Spacer()
                Text(creationPreview && generator.draft != nil ? "DRAFT" : "PREVIEW").font(.system(size: 9, weight: .bold)).padding(.horizontal, 8).padding(.vertical, 5).background(.white, in: Capsule())
            }
            if generator.draft != nil {
                Picker("Preview", selection: $creationPreview) {
                    Text("My choices").tag(false)
                    Text("Saved draft").tag(true)
                }.pickerStyle(.segmented).labelsHidden()
                if creationPreview {
                    Text(generator.packURL == nil ? generator.draftEngineName : generator.packEngineName)
                        .font(.system(size: 11)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
            }
            VStack(spacing: 10) {
                ZStack {
                    if showingSample, let example = studioSample(recipe.style) {
                        recipe.style.color.opacity(0.55)
                        Image(nsImage: example).resizable().interpolation(recipe.style == .pixels ? .none : .high)
                            .scaledToFit().padding(17)
                    } else if creationPreview && generator.packURL == nil {
                        (generator.recipe?.style ?? recipe.style).color.opacity(0.55)
                        previewCharacter.frame(height: 221)
                    } else {
                        Garden(night: pose == "sleep", still: still)
                        previewCharacter.frame(height: 221).offset(y: 12).id(replay)
                    }
                }.frame(maxWidth: .infinity).frame(height: 250).clipShape(RoundedRectangle(cornerRadius: 21))
                Text(previewCaption).font(.system(size: 13, weight: .bold, design: .rounded))
            }.padding(9).padding(.bottom, 6).background(.white, in: RoundedRectangle(cornerRadius: 27))
            if showingSample {
                Text("This kitten shows the finish. Your own character appears here after creation.")
                    .font(.system(size: 12)).foregroundStyle(TinyPalette.muted).fixedSize(horizontal: false, vertical: true)
            } else if creationPreview && generator.packURL == nil {
                Label("Still portrait · animations come next", systemImage: "photo").font(.system(size: 11)).foregroundStyle(.secondary)
            } else {
                HStack {
                    Picker("Try a little moment", selection: $pose) { ForEach(CharacterAction.allCases) { Text($0.title).tag($0.rawValue) } }
                    Button { replay = UUID() } label: { Image(systemName: "arrow.clockwise") }.buttonStyle(.borderless).help("Replay expression")
                }.font(.system(size: 11))
            }
            if creationPreview, generator.draft != nil {
                VStack(alignment: .leading, spacing: 10) {
                    Text(generator.packURL == nil ? "Does it feel like you?" : "Give every gesture a little look.").font(.system(size: 15, weight: .bold, design: .rounded))
                    Text(generator.packURL == nil ? "Check the face, hair, outfit and edges. Try another variation if something feels off." : "Check all \(CharacterAction.allCases.count) poses. Watch for changing faces, missing limbs or uneven frames before applying.")
                        .font(.system(size: 11)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    Button(applied ? "Using on my desktop ✓" : (generator.packURL == nil ? "Use this character" : "Use this animation pack")) { applyCreation() }.buttonStyle(.borderedProminent).disabled(generator.busy || applied)
                    if generator.packURL == nil {
                        Button("Create \(CharacterAction.allCases.count) matching animations") { requestAnimations() }.buttonStyle(.bordered).disabled(generator.busy || !generator.canGenerate || generator.checkingAccess)
                        Text("Walking, working, water, bedtime and more. This takes longer than a portrait.").font(.system(size: 10)).foregroundStyle(.secondary)
                    }
                }
            } else if !showingSample {
                Text("From a tiny wave to a cozy bedtime.").font(.system(size: 15, weight: .bold, design: .rounded))
                Text("Create a character first, then bring it to life with matching gestures for your daily reminders.").font(.system(size: 11)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                if recipe.subject == .person && library.hasArtwork { Text("\(CharacterAction.allCases.count - library.missingActions.count) of \(CharacterAction.allCases.count) actions ready").font(.system(size: 11, weight: .medium)).foregroundStyle(accent) }
                if recipe.subject != .person {
                    Text("Includes gestures, bedtime and reminder props").font(.system(size: 11, weight: .medium)).foregroundStyle(accent)
                    Button("Use this pixel \(recipe.subject == .cat ? "cat" : "dog") now") {
                        defaultPet = recipe.subject == .dog ? "dog" : "cat"; library.useOriginal()
                        model.preferences.friendship = false; model.companionVisible = true; model.visibilityChanged?()
                    }.buttonStyle(.bordered).disabled(generator.busy)
                    Text("The built-in pixel friend works without setup. Create a new character to apply your selected style.").font(.system(size: 10)).foregroundStyle(.secondary)
                }
                if library.hasSavedArtwork && !library.enabled {
                    Button("Use my saved character") { library.enabled = true }.buttonStyle(.borderless)
                }
            }
        }
    }

    @ViewBuilder private var previewCharacter: some View {
        if creationPreview, let draft = generator.draft {
            if generator.packURL != nil {
                TimelineView(.animation(minimumInterval: 1.0 / 20, paused: still)) { context in
                    CustomCharacterView(library: packPreview, activity: pose, time: context.date.timeIntervalSinceReferenceDate, still: still)
                }
            } else { Image(nsImage: draft).resizable().interpolation(generator.recipe?.style == .pixels ? .none : .high).scaledToFit().padding(6) }
        } else {
            TimelineView(.animation(minimumInterval: 1.0 / 20, paused: still)) { context in
                if recipe.subject == .person && library.hasArtwork { CustomCharacterView(library: library, activity: pose, time: context.date.timeIntervalSinceReferenceDate, still: still) }
                else { DefaultPixelPet(time: still ? 0 : context.date.timeIntervalSinceReferenceDate, activity: pose, dog: recipe.subject == .dog || (recipe.subject == .person && defaultPet == "dog"), neighbor: recipe.subject == .person ? BuiltinNeighbor.saved(defaultPet) : nil) }
            }
        }
    }

    private var footer: some View {
        HStack(spacing: 20) {
            VStack(alignment: .leading, spacing: 5) {
                if generator.busy {
                    HStack(spacing: 9) { ProgressView().controlSize(.small); Text(generator.status).font(.system(size: 11, weight: .medium)).lineLimit(2) }
                    ProgressView(value: Double(generator.completed), total: Double(generator.total)).frame(maxWidth: 360)
                } else {
                    Text(generator.status).font(.system(size: 11, weight: .medium)).lineLimit(2)
                    Label("Your reference photo is saved on this Mac.", systemImage: "lock").font(.system(size: 10)).foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
            if step > 0 && !generator.busy {
                Button("Back") { step -= 1 }.buttonStyle(.bordered).controlSize(.large)
            }
            if !generator.busy && step < 2 {
                Button(step == 0 ? "Pick a look →" : "Meet your companion →") { step += 1 }
                    .buttonStyle(.borderedProminent).controlSize(.large)
            } else if generator.busy { Button(generator.installing ? "Installing engine…" : "Stop creation") { generator.cancel() }.buttonStyle(.bordered).disabled(generator.installing) }
            else if !generator.canGenerate {
                Button { step = 2; showSetup = true } label: { Label("Set up to create", systemImage: "cpu") }.buttonStyle(.borderedProminent).controlSize(.large)
            } else {
                Button { requestPortrait() } label: {
                    Label(generator.draft == nil ? "Create my little companion" : "Create a new variation", systemImage: "sparkles")
                }.buttonStyle(.borderedProminent).controlSize(.large).disabled(!canCreate)
            }
        }.padding(.horizontal, 28).padding(.vertical, 17).frame(minHeight: 78).background(.white.opacity(0.75)).overlay(alignment: .top) { Divider().opacity(0.5) }
    }

    private func requestPortrait() {
        if generator.provider == .openAI { cloudAnimations = false; showCloudConfirmation = true }
        else { startPortrait() }
    }
    private func chooseStudioReference() {
        let previous = library.reference
        library.chooseReference()
        if library.reference !== previous { useDesktopReference = false; creationPreview = false }
    }
    private func requestAnimations() {
        if generator.provider == .openAI { cloudAnimations = true; showCloudConfirmation = true }
        else { generator.animate() }
    }
    private func startPortrait() {
        var approved: Data?
        if recipe.subject == .person && useDesktopReference && library.hasArtwork {
            guard let image = library.image(for: "idle", time: 0, still: true), let tiff = image.tiffRepresentation,
                  let bitmap = NSBitmapImageRep(data: tiff), let png = bitmap.representation(using: .png, properties: [:]) else {
                library.error = "The current character couldn't be used as a reference. Try selecting your uploaded photo."; return
            }
            approved = png
        }
        generator.create(reference: recipe.subject == .person ? library.root.appendingPathComponent("reference.png") : nil,
                         recipe: recipe, approvedCharacter: approved)
    }

    private func applyCreation() {
        do {
            if let pack = generator.packURL { try library.installPack(pack) }
            else if let portrait = generator.draftURL { try library.installPortrait(portrait, name: "\(generator.recipe?.style.title ?? "My character") · TinyMe", subject: generator.recipe?.subject ?? .person) }
            applied = true
        } catch { library.error = error.localizedDescription }
    }
}

private extension View {
    func studioCard() -> some View {
        background(.white.opacity(0.78), in: RoundedRectangle(cornerRadius: 17)).overlay(RoundedRectangle(cornerRadius: 17).stroke(Color.black.opacity(0.055)))
    }
}

extension CharacterStyle {
    var color: Color {
        switch self {
        case .pixels: return Color(red: 0.81, green: 0.76, blue: 0.98)
        case .paper: return Color(red: 0.98, green: 0.79, blue: 0.79)
        case .plush: return Color(red: 0.96, green: 0.84, blue: 0.66)
        case .toy: return Color(red: 0.72, green: 0.87, blue: 0.84)
        case .clay: return Color(red: 0.77, green: 0.85, blue: 0.97)
        }
    }
    var shortLabel: String {
        switch self { case .pixels: return "Pixel art"; case .paper: return "Sticker"; case .plush: return "Soft plush"; case .toy: return "3D toy"; case .clay: return "Handmade clay" }
    }
}

private let styleSamples: [CharacterStyle: NSImage] = {
    var samples: [CharacterStyle: NSImage] = [:]
    for style in CharacterStyle.allCases {
        if let url = Bundle.module.url(forResource: style.rawValue, withExtension: "png", subdirectory: "StudioResources") {
            samples[style] = NSImage(contentsOf: url)
        }
    }
    return samples
}()

private func studioSample(_ style: CharacterStyle) -> NSImage? { styleSamples[style] }
