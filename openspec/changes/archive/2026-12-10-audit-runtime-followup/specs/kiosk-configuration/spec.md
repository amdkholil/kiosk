# Spec Delta: kiosk-configuration

## ADDED Requirements

### Requirement: Field notifikasi deprecated

Field `notifications_enabled`, `ntfy_url`, dan `ntfy_topic` SHALL tetap dibaca agar config lama valid, tetapi nilainya SHALL diabaikan dengan warning deprecated.

#### Scenario: Config lama memuat ntfy

- **WHEN** file memuat `notifications_enabled` atau `ntfy_*`
- **THEN** config tetap valid, nilai diabaikan, dan warning deprecated dicatat

#### Scenario: Config tanpa ntfy

- **WHEN** file tidak memuat field notifikasi
- **THEN** tidak ada warning dan perilaku kiosk tidak berubah
