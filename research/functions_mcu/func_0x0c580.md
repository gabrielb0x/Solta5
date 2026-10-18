# func_0x0c580

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x08000c580) | `0x0000c580` |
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
  0c580:  mov r1, r0                        
  0c582:  movs r0, #0                       
  0c584:  ldr r2, [pc, #0xc]                -> peripheral
  0c586:  ldr r0, [r2, #4]                  
  0c588:  bic r0, r0, #0x700                
  0c58c:  orrs r0, r1                       
  0c58e:  str r0, [r2, #4]                  
  0c590:  bx lr                             
  ; --- literal pool @0x0c594 (1 words) - OUTSIDE function bounds ---
  0c594:  .word 0x40021000  ; peripheral
```
