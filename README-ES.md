# 🖥️ Guía Completa: VirtualBox con Secure Boot en Ubuntu

## 🚨 Problema Inicial

Al intentar usar VirtualBox con Secure Boot habilitado, aparece el siguiente error:

```
Kernel driver not installed (rc=-1908)
The VirtualBox Linux kernel driver is either not loaded or not set up correctly.
```

Esto ocurre porque Secure Boot requiere que todos los módulos del kernel estén firmados con una clave confiable, y Ubuntu no firma automáticamente los módulos de VirtualBox.

## 📋 Requisitos Previos

- ✅ Ubuntu con Secure Boot habilitado
- ✅ VirtualBox instalado
- ✅ Acceso root/sudo
- ✅ Conexión a internet

## 🔧 Solución Completa

### 🔍 Paso 1: Verificar el kernel actual

```
uname -r
```

Anota la versión del kernel, la necesitarás más adelante.

### 🔍 Paso 2: Verificar estado de los módulos

```
lsmod | grep vbox
```

Si no muestra nada, los módulos no están cargados (comportamiento esperado).

### 📦 Paso 3: Instalar dependencias necesarias

```
sudo apt install --reinstall linux-headers-$(uname -r) virtualbox-dkms dkms build-essential
```

Espera a que complete la instalación.

### ⚠️ Paso 4: Confirmar el problema de Secure Boot

```
sudo modprobe vboxdrv
```

**Resultado esperado:**
```
modprobe: ERROR: could not insert 'vboxdrv': Key was rejected by service
```

Este error confirma que Secure Boot está bloqueando los módulos sin firmar.

### 🗑️ Paso 5: Eliminar módulos actuales de VirtualBox

```
sudo dkms remove virtualbox/7.0.16 --all
```

**Nota:** Ajusta la versión (7.0.16) según tu instalación. Puedes verificarla con `dpkg -l | grep virtualbox`.

### 🔐 Paso 6: Instalar el script de firma de módulos

El script `sign-vbox.sh` y el instalador automático están disponibles en el directorio `scripts/` de este repositorio.

**Opción A: 🤖 Instalación Automática (Recomendado)**

```
cd scripts/
sudo ./install-signing-script.sh
```

Esto automáticamente:
1. 📁 Crea el directorio `/root/module-signing`
2. ⚙️ Instala y configura el script de firma
3. 🔧 Configura DKMS para usarlo

**Opción B: 🔧 Instalación Manual**

```
sudo mkdir -p /root/module-signing
sudo cp scripts/sign-vbox.sh /root/module-signing/
sudo chmod +x /root/module-signing/sign-vbox.sh
echo 'SIGN_TOOL="/root/module-signing/sign-vbox.sh"' | sudo tee /etc/dkms/virtualbox.conf
```

El script `sign-vbox.sh` maneja automáticamente:
- 📦 Descompresión de módulos comprimidos con zstd
- ✍️ Firma con SHA256 y claves MOK
- 🔄 Recompresión para compatibilidad

### 🔨 Paso 7: Recompilar módulos de VirtualBox

```
sudo dkms install virtualbox/7.0.16
```

**Salida esperada:**
```
Sign command: /usr/bin/kmodsign
Signing key: /var/lib/shim-signed/mok/MOK.priv
Public certificate (MOK): /var/lib/shim-signed/mok/MOK.der
Building module:
[...]
Signing module /var/lib/dkms/virtualbox/7.0.16/build/vboxdrv/vboxdrv.ko
Signing module /var/lib/dkms/virtualbox/7.0.16/build/vboxnetadp/vboxnetadp.ko
Signing module /var/lib/dkms/virtualbox/7.0.16/build/vboxnetflt/vboxnetflt.ko
[...]
```

**Nota importante:** Ubuntu usa automáticamente las claves MOK almacenadas en `/var/lib/shim-signed/mok/`. Estas claves se generan automáticamente durante la instalación de Ubuntu.

### 🔍 Paso 8: Verificar si la clave MOK de Ubuntu está enrollada

```
sudo mokutil --test-key /var/lib/shim-signed/mok/MOK.der
```

Si el resultado es **"is not enrolled"**, continúa con el siguiente paso.

### 🔑 Paso 9: Importar la clave MOK al firmware UEFI

```
sudo mokutil --import /var/lib/shim-signed/mok/MOK.der
```

Te pedirá que ingreses una contraseña **dos veces**. Esta es una contraseña temporal que solo usarás una vez en el siguiente reinicio. Elige algo simple y fácil de recordar (por ejemplo: "1234" o "password").

**Salida esperada:**
```
input password:
input password again:
```

### 🔄 Paso 10: Reiniciar el sistema para enrollar la clave

```
sudo reboot
```

### 🔵 Paso 11: Enrollar la clave en MOK Manager (Pantalla azul)

Durante el reinicio, **antes de que Ubuntu cargue**, aparecerá una **pantalla azul** llamada "**Perform MOK Management**" o "**MOK Manager**".

**Sigue estos pasos cuidadosamente:**

1. Usa las teclas de flecha para seleccionar **"Enroll MOK"**
2. Presiona Enter
3. Selecciona **"Continue"**
4. Presiona Enter
5. Cuando pregunte **"Enroll the key(s)?"**, selecciona **"Yes"**
6. Presiona Enter
7. Te pedirá la contraseña que creaste en el Paso 11. **Ingrésala** (no verás lo que escribes)
8. Presiona Enter
9. Selecciona **"Reboot"**
10. Presiona Enter

El sistema reiniciará y Ubuntu cargará normalmente.

### ✅ Paso 12: Verificar que los módulos se cargan correctamente

```
sudo modprobe vboxdrv
```

**Si no muestra ningún error**, significa que funcionó correctamente. La ausencia de output es una buena señal.

### 📊 Paso 13: Confirmar que los módulos están cargados

```
lsmod | grep vbox
```

**Resultado esperado:**
```
vboxnetadp             28672  0
vboxnetflt             32768  0
vboxdrv               696320  2 vboxnetadp,vboxnetflt
```

Deberías ver los tres módulos de VirtualBox cargados.

### 🚀 Paso 14: Iniciar VirtualBox

```
virtualbox
```

O abre VirtualBox desde el menú de aplicaciones.

---

## ⚠️ Problema Adicional: Conflicto con KVM

### 🚨 Síntoma

Al intentar iniciar una máquina virtual, aparece el siguiente error:

```
VirtualBox can't enable the AMD-V extension. Please disable the KVM kernel extension, 
recompile your kernel and reboot (VERR_SVM_IN_USE).
Result Code: NS_ERROR_FAILURE (0X80004005)
Component: ConsoleWrap
Interface: IConsole {6ac83d89-6ee7-4e33-8ae6-b257b2e81be8}
```

### 🔍 Causa

Los módulos KVM (Kernel-based Virtual Machine) están cargados y están usando la virtualización por hardware (AMD-V o Intel VT-x), bloqueando a VirtualBox.

### 🩹 Solución Temporal: Descargar módulos KVM

Para **AMD** (procesadores Ryzen, Athlon, etc.):
```
sudo rmmod kvm_amd
sudo rmmod kvm
```

Para **Intel** (procesadores Core i3/i5/i7/i9, etc.):
```
sudo rmmod kvm_intel
sudo rmmod kvm
```

Después de ejecutar estos comandos, intenta iniciar tu VM en VirtualBox nuevamente.

### 🛡️ Solución Permanente: Evitar que KVM cargue automáticamente

Si no usas KVM/QEMU y solo usas VirtualBox, puedes evitar que los módulos KVM se carguen en el arranque:

```
echo 'blacklist kvm' | sudo tee -a /etc/modprobe.d/blacklist-kvm.conf
echo 'blacklist kvm_amd' | sudo tee -a /etc/modprobe.d/blacklist-kvm.conf  # Para AMD
echo 'blacklist kvm_intel' | sudo tee -a /etc/modprobe.d/blacklist-kvm.conf  # Para Intel
```

Luego actualiza initramfs y reinicia:

```
sudo update-initramfs -u
sudo reboot
```

**⚠️ Nota:** Si usas tanto VirtualBox como herramientas basadas en KVM (como virt-manager, QEMU, etc.), **NO apliques la solución permanente**. En su lugar, usa la solución temporal descargando los módulos KVM solo cuando necesites usar VirtualBox.

---

## 🎯 Verificación Final

✅ **Si todo funcionó correctamente:**

- 📊 `lsmod | grep vbox` muestra tres módulos: vboxdrv, vboxnetflt, vboxnetadp
- 🚀 VirtualBox inicia sin errores sobre el kernel driver
- 💻 Puedes crear e iniciar máquinas virtuales sin problemas
- 🔒 Secure Boot sigue habilitado (verifica con `mokutil --sb-state`)

---

## 📝 Notas Importantes

### 🔄 Persistencia entre actualizaciones

- **Esta configuración persiste entre actualizaciones del kernel**
- Cada vez que se actualice el kernel, DKMS automáticamente:
  1. 🔨 Recompilará los módulos de VirtualBox
  2. ✍️ Los firmará con la clave MOK enrollada
  3. 📦 Los instalará en el nuevo kernel
- **No necesitas repetir el proceso de enrollamiento MOK**

### 📍 Ubicación de claves

- **🔑 Claves MOK de Ubuntu:** `/var/lib/shim-signed/mok/`
  - `MOK.priv` - Clave privada (usada para firmar)
  - `MOK.der` - Clave pública (enrollada en el firmware UEFI)
- **⚙️ Script de firma personalizado:** `/root/module-signing/sign-vbox.sh`
- **🔧 Configuración de DKMS:** `/etc/dkms/virtualbox.conf`

### 🛡️ Seguridad

- La clave privada (`MOK.priv`) está protegida con permisos 600 (solo root puede leerla)
- Esta clave solo puede firmar módulos del kernel, no ejecutables de usuario
- Secure Boot sigue protegiendo el proceso de arranque

### 🔧 Solución de problemas

Si después de una actualización del kernel VirtualBox deja de funcionar:

1. 🔍 Verifica que los módulos estén compilados:
   ```
   ls /lib/modules/$(uname -r)/updates/dkms/vbox*
   ```

2. 🔨 Si no existen, recompila:
   ```
   sudo dkms install virtualbox/$(dpkg -l | grep virtualbox-dkms | awk '{print $3}' | cut -d'-' -f1)
   ```

3. 🔑 Verifica que la clave MOK siga enrollada:
   ```
   sudo mokutil --test-key /var/lib/shim-signed/mok/MOK.der
   ```

4. ⚡ Intenta cargar los módulos:
   ```
   sudo modprobe vboxdrv
   lsmod | grep vbox
   ```

---

## 📚 Referencias

- [Ubuntu Secure Boot Documentation](https://wiki.ubuntu.com/UEFI/SecureBoot)
- [VirtualBox Manual - Secure Boot](https://www.virtualbox.org/manual/)
- [DKMS Documentation](https://github.com/dell/dkms)
- [MOK Utility Manual](https://manpages.ubuntu.com/manpages/jammy/man1/mokutil.1.html)

---

## 🙏 Créditos

Esta guía fue creada basándose en la experiencia práctica de resolución del problema de VirtualBox con Secure Boot en Ubuntu, compilando información de diversas fuentes de la comunidad Linux.

**📅 Última actualización:** Noviembre 2025  
**🧪 Probado en:** Ubuntu 24.04 LTS con kernel 6.14.0-35-generic  
**📦 Versión de VirtualBox:** 7.0.16

---

## 🛡️ Autores y reconocimiento

PX1 - devidence.dev ©

## 📄 Licencia

Este proyecto está licenciado bajo la Licencia MIT - consulta el archivo [LICENSE](LICENSE) para más detalles.
