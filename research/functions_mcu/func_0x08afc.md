# func_0x08afc

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x080008afc) | `0x00008afc` |
| code size | 14 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x20000f95 — RAM (r1)

## Calls (callees)

- `func_0x0218c` (0x0000218c, bl)

## Callers (callers / xrefs)

- `func_0x03668` (bl @0x0000366c)


## Disassembly

```asm
  08afc:  push {r4, lr}                     
  08afe:  bl #0x218c                        -> func_0x0218c
  08b02:  ldr r1, [pc, #8]                  -> RAM
  08b04:  str.w r0, [r1, #0xd]              
  08b08:  pop {r4, pc}                      
  ; --- literal pool @0x08b0c (1 words) - OUTSIDE function bounds ---
  08b0c:  .word 0x20000f95  ; RAM
```
