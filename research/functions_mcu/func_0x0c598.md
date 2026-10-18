# func_0x0c598

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x08000c598) | `0x0000c598` |
| code size | 20 B |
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
  0c598:  mov r1, r0                        
  0c59a:  movs r0, #0                       
  0c59c:  ldr r2, [pc, #0xc]                -> peripheral
  0c59e:  ldr r0, [r2, #4]                  
  0c5a0:  bic r0, r0, #0x3800               
  0c5a4:  orr.w r0, r0, r1, lsl #3          
  0c5a8:  str r0, [r2, #4]                  
  0c5aa:  bx lr                             
  ; --- literal pool @0x0c5ac (1 words) - OUTSIDE function bounds ---
  0c5ac:  .word 0x40021000  ; peripheral
```
