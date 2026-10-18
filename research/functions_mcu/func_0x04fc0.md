# func_0x04fc0

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x080004fc0) | `0x00004fc0` |
| code size | 52 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x20000b76 — RAM (r0)
- 0x20001743 — RAM (r0)
- 0x40020000 - peripheral (r1)

## Calls (callees)

- `func_0x04e38` (0x00004e38, bl)
- `func_0x04f58` (0x00004f58, bl)

## Callers (callers / xrefs)

- `func_0x04e30` (bl @0x00004e32)


## Disassembly

```asm
  04fc0:  push {r4, lr}                     
  04fc2:  ldr r1, [pc, #0x30]               -> peripheral
  04fc4:  lsls r0, r1, #8                   
  04fc6:  bl #0x4f58                        -> func_0x04f58
  04fca:  cbz r0, #0x4ff2                   
  04fcc:  ldr r1, [pc, #0x24]               -> peripheral
  04fce:  lsls r0, r1, #8                   
  04fd0:  bl #0x4e38                        -> func_0x04e38
  04fd4:  ldr r0, [pc, #0x20]               -> RAM
  04fd6:  ldrb r0, [r0]                     
  04fd8:  ldr r1, [pc, #0x1c]               -> RAM
  04fda:  ldrb r2, [r1, #1]                 
  04fdc:  movs r1, #1                       
  04fde:  lsls r1, r2                       
  04fe0:  bics r0, r1                       
  04fe2:  ldr r1, [pc, #0x14]               -> RAM
  04fe4:  strb r0, [r1]                     
  04fe6:  ldr r0, [pc, #0x14]               -> RAM
  04fe8:  ldrb r0, [r0]                     
  04fea:  bic r0, r0, #1                    
  04fee:  ldr r1, [pc, #0xc]                -> RAM
  04ff0:  strb r0, [r1]                     
  04ff2:  pop {r4, pc}                      
  ; --- literal pool @0x04ff4 (3 words) - OUTSIDE function bounds ---
  04ff4:  .word 0x40020000  ; peripheral
  04ff8:  .word 0x20001743  ; RAM
  04ffc:  .word 0x20000b76  ; RAM
```
