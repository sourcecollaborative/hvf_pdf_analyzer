#!/bin/sh
###############################################################################
#
# processGPRs.sh script (c) 2017 by Edward H. Trager
# and the Regents of the University of Michigan. ALL RIGHTS RESERVED.
#
#
# This script processing environment has the following dependencies:
#
# (1) A UNIX-y shell environment such as ``bash'' on Linux or OSX. 
#     Should also work on Windows with CYGWIN or something similar.
#     Probably ``csh'' or plain old ``sh'' would do. We don't really 
#     do anything fancy.
#
# (2) xargs. ``xargs'' appeared in PWB UNIX a long time ago, so I presume
#     it can be found everywhere unix-y nowadays ...
#
# (3) The companion ``processor.sh'' script which does the real work.
#
# (4) Node.js is required by the ``processor.sh'' script.
#
# (5) The ``jimp'' image processing library for Node.js. Get it from GitHub.
# 
# (6) The ``pdftopng'' tool which is part of Xpdf, now maintained by 
#     Glyph & Cog, LLC. Get it from http://www.foolabs.com/xpdf/index.html
#
################################################################################
echo "**** processGPRs.sh will save output in ``GlaucomaProgreesionPValues.data'' file. ****"
echo "     Beginning processing ..."
touch GlaucomaProgressionPValues.data
> GlaucomaProgressionPValues.data
ls *.pdf | xargs -n 1 ./gprocessor.sh >> GlaucomaProgressionPValues.data
echo "     Finished!"



