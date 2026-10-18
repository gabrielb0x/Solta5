# func_0x03a6c

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x080003a6c) | `0x00003a6c` |
| code size | 22 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x20000142 — RAM (r0)

## Calls (callees)

- 0x0dd80 (bl, outside function list)

## Callers (callers / xrefs)

- (not found in image code)


## Disassembly

```asm
  03a6c:  push {r4, lr}                     
  03a6e:  ldr r0, [pc, #0x14]               -> RAM
  03a70:  ldrb r0, [r0]                     
  03a72:  cmp r0, #1                        
  03a74:  bne #0x3a80                       
  03a76:  movs r0, #0                       
  03a78:  ldr r1, [pc, #8]                  -> RAM
  03a7a:  strb r0, [r1]                     
  03a7c:  bl #0xdd80                        -> 0x0dd80 (outside function list)
  03a80:  pop {r4, pc}                      
  ; --- literal pool @0x03a84 (1 words) - OUTSIDE function bounds ---
  03a84:  .word 0x20000142  ; RAM
```
