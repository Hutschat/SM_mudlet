-- Oberflaeche aufbauen, sobald das Paket geladen ist.
SM.gui.build()
SM.map.removeGenericMapper()
SM.map.symEnvs()
SM.map.showNumbers()
-- Nach Installation oder Update kam die Raum-Info schon vor dem Paket an.
-- Aktuellen Raum und Balken deshalb gleich auswerten.
SM.map.update()
SM.gui.vitalsUpdate()
