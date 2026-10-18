# func_0x0c540

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x08000c540) | `0x0000c540` |
| code size | 58 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x40021000 - peripheral (r2)

## Calls (callees)

- 0x0c576 (b, outside function list)

## Callers (callers / xrefs)

- (not found in image code)


## Disassembly

```asm
  0c540:  ldr r2, [pc, #0x38]               -> peripheral
  0c542:  ldr r2, [r2, #0x24]               
  0c544:  bic r2, r2, #0x70                 
  0c548:  ldr r3, [pc, #0x30]               -> peripheral
  0c54a:  str r2, [r3, #0x24]               
  0c54c:  mov r2, r3                        
  0c54e:  ldr r2, [r2, #0x24]               
  0c550:  orrs r2, r1                       
  0c552:  str r2, [r3, #0x24]               
  0c554:  cbz r0, #0xc566                   
  0c556:  cmp r0, #4                        
  0c558:  bne #0xc574                       
  0c55a:  mov r2, r3                        
  0c55c:  ldr r2, [r2, #0x24]               
  0c55e:  orr r2, r2, #4                    
  0c562:  str r2, [r3, #0x24]               
  0c564:  b #0xc576                         -> 0x0c576 (outside function list)
  0c566:  ldr r2, [pc, #0x14]               -> peripheral
  0c568:  ldr r2, [r2, #0x24]               
  0c56a:  bic r2, r2, #4                    
  0c56e:  ldr r3, [pc, #0xc]                -> peripheral
  0c570:  str r2, [r3, #0x24]               
  0c572:  b #0xc576                         -> 0x0c576 (outside function list)
  0c574:  nop                               
  0c576:  nop                               
  0c578:  bx lr                             
  ; --- literal pool @0x0c57c (1 words) - OUTSIDE function bounds ---
  0c57c:  .word 0x40021000  ; peripheral
```
