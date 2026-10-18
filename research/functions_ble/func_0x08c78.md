# func_0x08c78

| | |
|---|---|
| offset in file | `0x08c78` |
| vaddr (base 0x01800000) | `0x01808c78` |
 | code size | 70 B |
| region | flash driver / OTA code (PLAIN) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x00201bcc — RAM (r1)
- 0x00201bce — RAM (r0)
- 0x00201bd0 — RAM (r0)
- 0x00206838 — RAM (r0)
- 0x21600002 - other (r0)
- 0x40058000 - peripheral (r0)

## Calls (callees)

- 0x015f5b92 (bl, outside function list)
- 0x016158ce (bl, outside function list)
- 0x0161592a (bl, outside function list)
- 0x018084d0 (b, outside function list)

## Callers (callers / xrefs)

- (not found in open regions)

## Disassembly

```asm
  01808c78:  push {r4, lr}                     
  01808c7a:  movs r1, #1                       
  01808c7c:  lsls r0, r1, #0xb                 
  01808c7e:  bl #0x161592a                     
  01808c82:  ldr r0, [pc, #0x1b4]              (RAM)
  01808c84:  movs r4, #0                       
  01808c86:  strb r4, [r0, #3]                 
  01808c88:  ldr r0, [pc, #0x1b0]              (peripheral)
  01808c8a:  ldr.w r3, [r0, #0x33c]            
  01808c8e:  movs r2, #1                       
  01808c90:  movw r1, #0x447                   
  01808c94:  ldr r0, [pc, #0x198]              
  01808c96:  bl #0x15f5b92                     
  01808c9a:  ldr r1, [pc, #0x1a4]              (RAM)
  01808c9c:  ldrsb.w r0, [r1]                  
  01808ca0:  cmp r0, #0                        
  01808ca2:  ble #0x1808ca8                    
  01808ca4:  subs r0, r0, #1                   
  01808ca6:  strb r0, [r1]                     
  01808ca8:  ldrb r0, [r1]                     
  01808caa:  cmp r0, #0                        
  01808cac:  bne #0x1808cbc                    
  01808cae:  ldr r0, [pc, #0x194]              (RAM)
  01808cb0:  ldrh r1, [r0]                     
  01808cb2:  movs r0, #0xda                    
  01808cb4:  bl #0x16158ce                     
  01808cb8:  ldr r0, [pc, #0x18c]              (RAM)
  01808cba:  strh r4, [r0]                     
  01808cbc:  b #0x18084d0                      -> 0x084d0 (outside function list)
  ; --- literal pool @0x08e30 (1 words) - OUTSIDE function bounds ---
  08e30:  .word 0x21600002
  ; --- literal pool @0x08e38 (5 words) - OUTSIDE function bounds ---
  08e38:  .word 0x00206838  ; RAM
  08e3c:  .word 0x40058000  ; peripheral
  08e40:  .word 0x00201bcc  ; RAM
  08e44:  .word 0x00201bd0  ; RAM
  08e48:  .word 0x00201bce  ; RAM
```
