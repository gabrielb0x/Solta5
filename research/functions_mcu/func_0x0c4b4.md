# func_0x0c4b4

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x08000c4b4) | `0x0000c4b4` |
| code size | 18 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x40021000 - peripheral (r2)

## Calls (callees)

- (none)

## Callers (callers / xrefs)

- (not found in image code)


## Disassembly

```asm
  0c4b4:  mov r1, r0                        
  0c4b6:  movs r0, #0                       
  0c4b8:  ldr r2, [pc, #0xc]                -> peripheral
  0c4ba:  ldr r0, [r2, #4]                  
  0c4bc:  bic r0, r0, #0xf0                 
  0c4c0:  orrs r0, r1                       
  0c4c2:  str r0, [r2, #4]                  
  0c4c4:  bx lr                             
  ; --- literal pool @0x0c4c8 (1 words) - OUTSIDE function bounds ---
  0c4c8:  .word 0x40021000  ; peripheral
```
