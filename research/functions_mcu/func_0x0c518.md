# func_0x0c518

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x08000c518) | `0x0000c518` |
| code size | 34 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x40021000 - peripheral (r1)

## Calls (callees)

- 0x0c536 (b, outside function list)

## Callers (callers / xrefs)

- `func_0x10cdc` (bl @0x00010cea)


## Disassembly

```asm
  0c518:  ldr r1, [pc, #0x20]               -> peripheral
  0c51a:  ldr r1, [r1]                      
  0c51c:  bic r1, r1, #1                    
  0c520:  ldr r2, [pc, #0x18]               -> peripheral
  0c522:  str r1, [r2]                      
  0c524:  cmp r0, #1                        
  0c526:  bne #0xc534                       
  0c528:  mov r1, r2                        
  0c52a:  ldr r1, [r1]                      
  0c52c:  orr r1, r1, #1                    
  0c530:  str r1, [r2]                      
  0c532:  b #0xc536                         -> 0x0c536 (outside function list)
  0c534:  nop                               
  0c536:  nop                               
  0c538:  bx lr                             
  ; --- literal pool @0x0c53c (1 words) - OUTSIDE function bounds ---
  0c53c:  .word 0x40021000  ; peripheral
```
