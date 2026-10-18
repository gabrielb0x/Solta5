# func_0x117d4

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x0800117d4) | `0x000117d4` |
| code size | 172 B |
| region | code D (0x11894 tbb machine, 0x11cb4 OTA-init) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x20000a48 — RAM (r1)
- 0x20001384 — RAM (r0)

## Calls (callees)

- 0x011a4 (bl, outside function list)
- 0x011d6 (bl, outside function list)
- `func_0x08a50` (0x00008a50, bl)
- `func_0x0ab0c` (0x0000ab0c, bl)
- 0x0accc (bl, outside function list)
- 0x10f24 (bl, outside function list)
- 0x10f54 (bl, outside function list)
- 0x117fa (b, outside function list)
- 0x117fe (b, outside function list)
- 0x11870 (b, outside function list)
- 0x11878 (b, outside function list)

## Callers (callers / xrefs)

- `func_0x03cac` (bl @0x00003d4c)
- `func_0x03cac` (bl @0x00003d6e)


## Internal blocks (b/b.w/cbz targets inside the function; loop headers excluded)

- `0x117f6..0x117fa` (4 B); targets from: 0x117f2
- `0x117fa..0x117fe` (4 B); targets from: 0x117e8
- `0x117fe..0x11878` (122 B); targets from: 0x117f4
- `0x11878..0x11880` (8 B); targets from: 0x11838

## Disassembly

```asm
  117d4:  push {r4, r5, r6, lr}             
  117d6:  sub sp, #0x50                     
  117d8:  mov r5, r0                        
  117da:  mov r6, r1                        
  117dc:  movs r4, #0                       
  117de:  movs r1, #0x30                    
  117e0:  add r0, sp, #0x20                 
  117e2:  bl #0x11d6                        -> 0x011d6 (outside function list)
  117e6:  nop                               
  117e8:  b #0x117fa                        -> 0x117fa (outside function list)
  117ea:  add r0, sp, #0x20                 
  117ec:  bl #0xab0c                        -> func_0x0ab0c
  117f0:  cmp r0, #1                        
  117f2:  bne #0x117f6                      
  117f4:  b #0x117fe                        -> 0x117fe (outside function list)
  117f6:  adds r0, r4, #1                   
  117f8:  uxtb r4, r0                       
  117fa:  cmp r4, #3                        
  117fc:  blt #0x117ea                      
  117fe:  nop                               
  11800:  ldr r0, [pc, #0x7c]               -> RAM
  11802:  ldr.w r0, [r0, #0x17]             
  11806:  str r0, [sp, #0x20]               
  11808:  ldr r0, [pc, #0x74]               -> RAM
  1180a:  ldr.w r0, [r0, #0x1b]             
  1180e:  str r0, [sp, #0x24]               
  11810:  ldr r0, [pc, #0x6c]               -> RAM
  11812:  ldr.w r0, [r0, #0x2f]             
  11816:  str r0, [sp, #0x28]               
  11818:  ldr r0, [pc, #0x64]               -> RAM
  1181a:  ldrh.w r0, [r0, #0x2d]            
  1181e:  strh.w r0, [sp, #0x30]            
  11822:  strh.w r5, [sp, #0x32]            
  11826:  strh.w r6, [sp, #0x34]            
  1182a:  movs r1, #0x16                    
  1182c:  add r0, sp, #0x20                 
  1182e:  bl #0x8a50                        -> func_0x08a50
  11832:  strh.w r0, [sp, #0x36]            
  11836:  movs r4, #0                       
  11838:  b #0x11878                        -> 0x11878 (outside function list)
  1183a:  movs r2, #0x20                    
  1183c:  add r1, sp, #0x30                 
  1183e:  mov r0, sp                        
  11840:  bl #0x11a4                        -> 0x011a4 (outside function list)
  11844:  add r0, sp, #0x20                 
  11846:  ldm r0, {r0, r1, r2, r3}          
  11848:  bl #0xaccc                        -> 0x0accc (outside function list)
  1184c:  cbz r0, #0x11874                  
  1184e:  add r0, sp, #0x20                 
  11850:  bl #0xab0c                        -> func_0x0ab0c
  11854:  cbz r0, #0x11874                  
  11856:  movs r0, #1                       
  11858:  ldr r1, [pc, #0x28]               -> RAM
  1185a:  strb r0, [r1]                     
  1185c:  ldrh.w r0, [sp, #0x32]            
  11860:  bl #0x10f24                       -> 0x10f24 (outside function list)
  11864:  ldrh.w r1, [sp, #0x34]            
  11868:  uxtb r0, r1                       
  1186a:  bl #0x10f54                       -> 0x10f54 (outside function list)
  1186e:  movs r0, #1                       
  11870:  add sp, #0x50                     
  11872:  pop {r4, r5, r6, pc}              
  11874:  adds r0, r4, #1                   
  11876:  uxtb r4, r0                       
  11878:  cmp r4, #3                        
  1187a:  blt #0x1183a                      
  1187c:  movs r0, #0                       
  1187e:  b #0x11870                        -> 0x11870 (outside function list)
  ; --- literal pool @0x11880 (2 words) - OUTSIDE function bounds ---
  11880:  .word 0x20001384  ; RAM
  11884:  .word 0x20000a48  ; RAM
```
