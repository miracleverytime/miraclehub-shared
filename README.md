# Miracle Hub — Shared Framework Runtime

Repository ini berfungsi sebagai **Central Host Runtime** untuk seluruh modul UI dan sistem framework Miracle Hub. Modul di repo ini di-fetch secara remote (`game:HttpGet`) oleh `loader.lua` di masing-masing repositori map.

## Modul Framework:
- `ui.lua`: Framework UI desktop (Neo Gunmetal + Teal, Data-Driven)
- `ui.mobile.lua`: Framework UI mobile touch-optimized (Data-Driven)
- `ultralow.lua`: Optimasi grafis ekstrem (Lighting, LOD, Weather, Deco, plus hook `GameCleanup`)
- `bootstrap.lua`: Window drag, modal close, minimize/restore, search box, reveal animation

> **Catatan Developer:**
> Untuk membuat script map baru, gunakan repositori template **`MiracleHub-Template`**, bukan repo ini.
