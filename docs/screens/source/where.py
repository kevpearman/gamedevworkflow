"""Folders used by these scripts. Set PORTRAIT_WORK and HUMAN_DATA to change them."""
import os
REPO=os.path.abspath(os.path.join(os.path.dirname(__file__),'..','..','..'))
WORK=os.environ.get('PORTRAIT_WORK',os.path.expanduser('~/portrait-work'))
HUMAN=os.environ.get('HUMAN_DATA',os.path.join(WORK,'human-data'))
for d in('r','p','b'): os.makedirs(os.path.join(WORK,d),exist_ok=True)
