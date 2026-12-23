# {{PRODUCT_NAME}}

Flutter starter for a Pickforge app. One action shows loading, a recoverable failure, Retry and success. The first attempt fails halfway on purpose.

| Field | Value |
| --- | --- |
| Name | {{PRODUCT_NAME}} |
| Slug | `{{PRODUCT_SLUG}}` |
| Symbol | {{SYMBOL}} |
| Portrait | {{PORTRAIT}} |
| Platforms | {{PLATFORMS}} |

```sh
fvm install
fvm flutter create --project-name {{PRODUCT_SNAKE}} --platforms {{PLATFORMS}} .
fvm flutter pub get
fvm flutter test
fvm flutter run
```

Theme and controls come from `pickforge_brand`: `ForgeTheme`, `ForgeButton`, `ForgeProgress` and `ForgeRetry`. Reduced motion follows `MediaQuery.disableAnimations`. `pickforge_brand` is pinned to a Git commit of pickforge/pickforge-platform in `pubspec.yaml`. The canonical design guide is [CATALOGUE.md](https://github.com/pickforge/pickforge-platform/blob/main/design/CATALOGUE.md).

Release builds and signing run in CI on a `v*` tag, and releases stay drafts until a person publishes them. Draft release notes in `docs/releases/UNRELEASED.md`. When the product ships an installer, the copy on pickforge.dev must match `scripts/install.sh`. Studio tooling discovers installed products, so do not register {{PRODUCT_SLUG}} by hand anywhere. Keep local data in `~/.pickforge/{{PRODUCT_SLUG}}/` or the OS standard directories.
