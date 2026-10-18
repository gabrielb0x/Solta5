# func_0x0c60c

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x08000c60c) | `0x0000c60c` |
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
  0c60c:  mov r1, r0                        
  0c60e:  movs r0, #0                       
  0c610:  ldr r2, [pc, #0xc]                -> peripheral
  0c612:  ldr r0, [r2, #4]                  
  0c614:  bic r0, r0, #3                    
  0c618:  orrs r0, r1                       
  0c61a:  str r0, [r2, #4]                  
  0c61c:  bx lr                             
  ; --- literal pool @0x0c620 (1 words) - OUTSIDE function bounds ---
  0c620:  .word 0x40021000  ; peripheral
```
