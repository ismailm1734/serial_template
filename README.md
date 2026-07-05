# serial_template

Tang Nano 9K (GW1NR-9) üzerinde çalışan, UART üzerinden kontrol edilen MM:SS formatlı bir geri sayım (countdown) timer tasarımı. CS303 dönem projesi için hazırlanmıştır.

## Özellikler

- **UART ile hane girişi**: Bilgisayardan seri port (115200 baud) üzerinden gönderilen ASCII rakamlar (`'0'`–`'9'`), sağdan sola kaydırılarak dört haneli göstergeye yazılır.
- **Geri sayım**: `BTN0` (active-low) tuşuna basıldığında, ekranda görünen MM:SS değerinden itibaren saniyede bir geri sayım başlar.
- **Otomatik durma**: Sayaç `00:00`'a ulaştığında otomatik olarak durur.
- **Reset**: `sys_rst_n` sinyali ile sayaç `00:00`'a sıfırlanır.
- **7 segment gösterim**: 4 haneli multipleksli 7-segment ekranda `MM:SS` formatında gösterim (ortadaki `:` efekti bir DP LED'i ile sağlanır).
- **UART byte göstergesi**: Gelen son byte, `led` çıkışında ASCII değeri olarak görüntülenir.

## Donanım

| Parametre | Değer |
|---|---|
| Hedef FPGA | Tang Nano 9K (GW1NR-9, GW1NR-LV9QN88PC6/I5) |
| Sistem saati | 27 MHz (`sys_clk`) |
| UART baud rate | 115200 bps |
| EDA aracı | Gowin EDA (V1.9.11.03 Education) |

Pin yerleşimi için `src/cs303.cst` dosyasına bakınız.

## Dosya yapısı

```
src/
  serial_template.v   Üst modül: 7-segment sürücü, UART alıcı ve mydesign bağlantısı
  mydesign.v          Zamanlayıcı çekirdeği: UART hane girişi, buton debounce, geri sayım mantığı
  uart_rx.v           Genel amaçlı UART alıcı (state machine tabanlı)
  cs303.cst           Fiziksel kısıtlama dosyası (pin ataması)
serial_template.gprj  Gowin EDA proje dosyası
```

> Not: Sentez/place-and-route çıktıları (`impl/`) tekrar üretilebilir olduğu için depoya dahil edilmemiştir.

## Kullanım

1. Projeyi Gowin EDA ile açın (`serial_template.gprj`).
2. Sentez ve place-and-route işlemlerini çalıştırıp bitstream üretin.
3. Tang Nano 9K kartına yükleyin.
4. Bir terminal programıyla (ör. `screen`, `minicom`, PuTTY) 115200 baud'da kartın UART portuna bağlanın.
5. `0`–`9` arası rakamlar göndererek MM:SS değerini girin, `BTN0`'a basarak geri sayımı başlatın.
